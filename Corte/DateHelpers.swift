//
//  DateHelpers.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import Foundation

/// Format a numeric amount with a given currency code for display.
func formatAmount(_ amount: Double, currencyCode: String) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.currencyCode = currencyCode
    formatter.maximumFractionDigits = 2
    formatter.minimumFractionDigits = 0
    return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
}

/// Returns the next calendar date when the given day-of-month occurs (1–31).
/// For days past the last day of the month (e.g. 31 in February), uses the last day of that month.
func nextDate(forDayOfMonth day: Int, from reference: Date = Date()) -> Date {
    let cal = Calendar.current
    let normalizedDay = min(31, max(1, day))
    var comp = cal.dateComponents([.year, .month], from: reference)
    comp.day = normalizedDay
    guard var date = cal.date(from: comp) else { return reference }
    let range = cal.range(of: .day, in: .month, for: date)!
    let lastDay = range.count
    if normalizedDay > lastDay {
        comp.day = lastDay
        date = cal.date(from: comp) ?? date
    }
    if date < reference || cal.isDate(date, inSameDayAs: reference) {
        date = cal.date(byAdding: .month, value: 1, to: date) ?? date
        let range2 = cal.range(of: .day, in: .month, for: date)!
        let lastDay2 = range2.count
        comp = cal.dateComponents([.year, .month], from: date)
        comp.day = min(normalizedDay, lastDay2)
        date = cal.date(from: comp) ?? date
    }
    return date
}

/// Returns the most recent calendar date (on or before `reference`) when the given day-of-month occurred.
/// Used e.g. for "start of current billing cycle" (last cutoff in the past).
func lastDate(forDayOfMonth day: Int, from reference: Date = Date()) -> Date {
    let cal = Calendar.current
    let normalizedDay = min(31, max(1, day))
    var comp = cal.dateComponents([.year, .month], from: reference)
    comp.day = normalizedDay
    guard var date = cal.date(from: comp) else { return reference }
    let range = cal.range(of: .day, in: .month, for: date)!
    let lastDay = range.count
    if normalizedDay > lastDay {
        comp.day = lastDay
        date = cal.date(from: comp) ?? date
    }
    if date > reference {
        date = cal.date(byAdding: .month, value: -1, to: date) ?? date
        let range2 = cal.range(of: .day, in: .month, for: date)!
        comp = cal.dateComponents([.year, .month], from: date)
        comp.day = min(normalizedDay, range2.count)
        date = cal.date(from: comp) ?? date
    }
    return cal.startOfDay(for: date)
}

/// Number of calendar days from one date to another (start of day to start of day).
func daysFrom(_ from: Date, to: Date) -> Int {
    let cal = Calendar.current
    let start = cal.startOfDay(for: from)
    let end = cal.startOfDay(for: to)
    return cal.dateComponents([.day], from: start, to: end).day ?? 0
}

/// Event kind for upcoming display.
enum BillingEventKind: String {
    case charge = "Charge"
    case cutoff = "Cutoff"
    case paymentDue = "Payment due"

    var localizedLabel: String {
        switch self {
        case .charge: return L10n.string("event.charge")
        case .cutoff: return L10n.string("event.cutoff")
        case .paymentDue: return L10n.string("event.paymentDue")
        }
    }
}

struct BillingEvent: Identifiable {
    let id: String
    let date: Date
    let kind: BillingEventKind
    let itemName: String
    let itemColorHex: String
}

/// Collects all relevant billing events (charge, and for credit cards cutoff and payment due) in the next `dayCount` days.
func upcomingBillingEvents(from items: [BillingItem], withinDayCount dayCount: Int = 14, from reference: Date = Date()) -> [BillingEvent] {
    let cal = Calendar.current
    let endDate = cal.date(byAdding: .day, value: dayCount, to: reference) ?? reference
    var events: [BillingEvent] = []
    for item in items {
        let chargeDate = nextDate(forDayOfMonth: item.chargeDayOfMonth, from: reference)
        if chargeDate <= endDate {
            events.append(BillingEvent(
                id: "\(item.name)-charge-\(chargeDate.timeIntervalSince1970)",
                date: chargeDate,
                kind: .charge,
                itemName: item.name,
                itemColorHex: item.colorHex
            ))
        }
        if item.isCreditCard {
            if item.cutoffDayOfMonth > 0 {
                let cutoffDate = nextDate(forDayOfMonth: item.cutoffDayOfMonth, from: reference)
                if cutoffDate <= endDate {
                    events.append(BillingEvent(
                        id: "\(item.name)-cutoff-\(cutoffDate.timeIntervalSince1970)",
                        date: cutoffDate,
                        kind: .cutoff,
                        itemName: item.name,
                        itemColorHex: item.colorHex
                    ))
                }
            }
            if item.paymentDeadlineDayOfMonth > 0 {
                let dueDate = nextDate(forDayOfMonth: item.paymentDeadlineDayOfMonth, from: reference)
                if dueDate <= endDate {
                    events.append(BillingEvent(
                        id: "\(item.name)-due-\(dueDate.timeIntervalSince1970)",
                        date: dueDate,
                        kind: .paymentDue,
                        itemName: item.name,
                        itemColorHex: item.colorHex
                    ))
                }
            }
        }
    }
    return events.sorted { $0.date < $1.date }
}
