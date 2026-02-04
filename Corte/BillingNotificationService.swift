//
//  BillingNotificationService.swift
//  Corte
//
//  Schedules local notifications for billing items: charge day (subscriptions) or cutoff day (credit cards).
//  Only schedules for the next calendar month; respects the 64 pending notification limit.
//

import Foundation
import UserNotifications

private let maxPendingNotifications = 64
private let notificationHour = 9
private let notificationMinute = 0
private let identifierPrefix = "corte-"
private let daysBeforeMax = 30

/// A scheduled local notification for a billing item (charge or cutoff reminder).
struct ScheduledBillingNotification: Identifiable {
    let id: String
    let title: String
    let body: String
    let fireDate: Date
    /// "charge" or "cutoff"
    let kind: String
}

enum BillingNotificationService {
    /// Request notification permission. Call before scheduling; does not re-prompt if already determined.
    static func requestAuthorizationIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .authorized, .provisional:
            return true
        case .denied, .ephemeral:
            return false
        @unknown default:
            return false
        }
    }

    /// Schedules notifications for the next calendar month for all items that have notificationDaysBefore set.
    /// Removes existing next-month Corte notifications first, then adds up to 64 new ones (by fire date).
    static func scheduleNextMonthIfNeeded(items: [BillingItem]) async {
        guard await requestAuthorizationIfNeeded() else { return }
        let cal = Calendar.current
        let now = Date()
        guard let startOfThisMonth = cal.date(from: cal.dateComponents([.year, .month], from: now)),
              let firstDayNextMonth = cal.date(byAdding: .month, value: 1, to: startOfThisMonth) else { return }
        let nextMonthYear = cal.component(.year, from: firstDayNextMonth)
        let nextMonthMonth = cal.component(.month, from: firstDayNextMonth)
        let yearMonth = String(format: "%04d%02d", nextMonthYear, nextMonthMonth)

        var candidates: [(fireDate: Date, request: UNNotificationRequest)] = []
        for item in items {
            guard let daysBefore = item.notificationDaysBefore else { continue }
            let targetDay: Int
            let kind: String
            if item.isCreditCard {
                guard item.cutoffDayOfMonth > 0 else { continue }
                targetDay = item.cutoffDayOfMonth
                kind = "cutoff"
            } else {
                targetDay = item.chargeDayOfMonth
                kind = "charge"
            }
            let targetDate = nextDate(forDayOfMonth: targetDay, from: firstDayNextMonth)
            guard cal.component(.month, from: targetDate) == nextMonthMonth else { continue }
            let targetStartOfDay = cal.startOfDay(for: targetDate)
            guard var fireDate = cal.date(byAdding: .day, value: -daysBefore, to: targetStartOfDay) else { continue }
            fireDate = cal.date(bySettingHour: notificationHour, minute: notificationMinute, second: 0, of: fireDate) ?? fireDate
            if fireDate < now { continue }
            let sanitizedID = item.uniqueID.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: "+", with: "_")
            let identifier = "\(identifierPrefix)\(sanitizedID)-\(yearMonth)-\(kind)"
            let (title, body) = notificationContent(item: item, kind: kind, daysBefore: daysBefore)
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate), repeats: false)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            candidates.append((fireDate, request))
        }
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let toRemove = pending.filter { $0.identifier.hasPrefix(identifierPrefix) && $0.identifier.contains(yearMonth) }.map(\.identifier)
        if !toRemove.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: toRemove)
        }
        let sorted = candidates.sorted { $0.fireDate < $1.fireDate }
        let toAdd = Array(sorted.prefix(maxPendingNotifications)).map(\.request)
        for request in toAdd {
            try? await center.add(request)
        }
    }

    /// Removes all pending notifications for this item and reschedules next month using the full list.
    static func rescheduleNotifications(for item: BillingItem, allItems: [BillingItem]) async {
        removePendingNotifications(for: item)
        await scheduleNextMonthIfNeeded(items: allItems)
    }

    /// Removes all pending notification requests whose identifier contains this item's uniqueID.
    static func removePendingNotifications(for item: BillingItem) {
        let sanitizedID = item.uniqueID.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: "+", with: "_")
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let toRemove = requests.filter { $0.identifier.contains(sanitizedID) }.map(\.identifier)
            if !toRemove.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: toRemove)
            }
        }
    }

    /// Returns pending notifications scheduled for this item (charge or cutoff reminders).
    static func pendingNotifications(for item: BillingItem) async -> [ScheduledBillingNotification] {
        let sanitizedID = item.uniqueID.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: "+", with: "_")
        print("Looking for notifications for item with ID: \(sanitizedID)")
        let center = UNUserNotificationCenter.current()
        let requests = await center.pendingNotificationRequests()
        return requests
            .filter { $0.identifier.contains(sanitizedID) }
            .compactMap { request -> ScheduledBillingNotification? in
                guard let trigger = request.trigger as? UNCalendarNotificationTrigger,
                      let fireDate = trigger.nextTriggerDate() else { return nil }
                let kind = request.identifier.hasSuffix("-cutoff") ? "cutoff" : "charge"
                return ScheduledBillingNotification(
                    id: request.identifier,
                    title: request.content.title,
                    body: request.content.body,
                    fireDate: fireDate,
                    kind: kind
                )
            }
            .sorted { $0.fireDate < $1.fireDate }
    }

    private static func notificationContent(item: BillingItem, kind: String, daysBefore: Int) -> (title: String, body: String) {
        let name = item.name
        if kind == "charge" {
            let body = daysBefore == 0 ? L10n.string("notification.charge.today") : L10n.format("notification.charge.days", daysBefore)
            return (name, body)
        } else {
            let body = daysBefore == 0 ? L10n.string("notification.cutoff.today") : L10n.format("notification.cutoff.days", daysBefore)
            return (name, body)
        }
    }
}
