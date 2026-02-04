//
//  BillingItemDetailView.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftUI
import SwiftData
import Foundation
import UIKit

struct BillingItemDetailView: View {
    @Environment(\.colorScheme) private var colorScheme
    let item: BillingItem
    @State private var scheduledNotifications: [ScheduledBillingNotification] = []

    private var categoryDisplayName: String {
        BillingCategory(rawValue: item.category)?.localizedName ?? item.category
    }

    private var accentColor: Color {
        Color(hex: item.colorHex) ?? Color(hex: BillingItemColors.defaultHex) ?? .gray
    }

    private var formColor: Color {
        colorScheme == .dark
            ? accentColor.darker(by: BillingFormTheme.formOpacity)
            : accentColor.lighter(by: BillingFormTheme.formOpacity)
    }

    private var backgroundColor: Color {
        colorScheme == .dark
            ? accentColor.darker(by: BillingFormTheme.backgroundOpacity)
            : accentColor.lighter(by: BillingFormTheme.backgroundOpacity)
    }

    var body: some View {
        List {
            Section(L10n.string("section.details")) {
                LabeledContent(L10n.string("section.type"), value: item.uniqueID)
                    .listRowBackground(formColor)
                LabeledContent(L10n.string("section.type"), value: item.type.displayName)
                    .listRowBackground(formColor)
                LabeledContent(L10n.string("form.category"), value: categoryDisplayName)
                    .listRowBackground(formColor)
//                LabeledContent(L10n.string("form.color")) {
//                    HStack(spacing: 6) {
//                        RoundedRectangle(cornerRadius: 4)
//                            .fill(accentColor)
//                            .frame(width: 24, height: 24)
//                        Text(item.colorHex)
//                            .font(.caption)
//                            .foregroundStyle(.secondary)
//                    }
//                }
                .listRowBackground(formColor)
                LabeledContent(L10n.string("form.chargeDay"), value: "\(item.chargeDayOfMonth)")
                    .listRowBackground(formColor)
                LabeledContent(L10n.string("daysToGo"), value: item.daysToGoDisplayText)
                    .listRowBackground(formColor)
                LabeledContent(L10n.string("form.amount"), value: item.formattedAmount ?? L10n.string("form.amount.empty"))
                    .listRowBackground(formColor)
                if let updated = item.amountLastUpdatedAt {
                    LabeledContent(L10n.string("form.amount.lastUpdated"), value: updated.formatted(date: .abbreviated, time: .omitted))
                        .listRowBackground(formColor)
                }
                if let days = item.notificationDaysBefore {
                    let label = item.isCreditCard ? L10n.string("form.notify.beforeCutoffDay") : L10n.string("form.notify.beforeChargeDay")
                    let value = days == 0 ? L10n.string("form.notify.sameDay") : L10n.format("form.notify.daysBefore", days)
                    LabeledContent(label, value: value)
                        .listRowBackground(formColor)
                }
            }

            if item.isCreditCard {
                Section(L10n.string("section.creditCard")) {
                    if item.isAmountPossiblyStale {
                        Label(L10n.string("form.amount.staleWarning"), systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .listRowBackground(formColor)
                    }
                    if item.cutoffDayOfMonth > 0 {
                        LabeledContent(L10n.string("form.cutoffDay"), value: "\(item.cutoffDayOfMonth)")
                            .listRowBackground(formColor)
                    }
                    if item.paymentDeadlineDayOfMonth > 0 {
                        LabeledContent(L10n.string("form.paymentDueDay"), value: "\(item.paymentDeadlineDayOfMonth)")
                            .listRowBackground(formColor)
                    }
                    if let lastFour = item.lastFourDigits, !lastFour.isEmpty {
                        LabeledContent(L10n.string("form.lastFourDigits"), value: "•••• \(lastFour)")
                            .listRowBackground(formColor)
                    }
                }
            }

            if !scheduledNotifications.isEmpty {
                Section(L10n.string("section.scheduledReminders")) {
                    ForEach(scheduledNotifications) { notification in
                        ScheduledNotificationRow(notification: notification, formColor: formColor)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            scheduledNotifications = await BillingNotificationService.pendingNotifications(for: item)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            Task {
                scheduledNotifications = await BillingNotificationService.pendingNotifications(for: item)
            }
        }
        .background(backgroundColor)
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    BillingItemFormView(item: item)
                } label: {
                    Text(L10n.string("item.edit"))
                }
            }
        }
        .tint(accentColor)
    }
}

// MARK: - Scheduled notification row

private struct ScheduledNotificationRow: View {
    let notification: ScheduledBillingNotification
    let formColor: Color

    private var kindLabel: String {
        notification.kind == "cutoff" ? L10n.string("event.cutoff") : L10n.string("event.charge")
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(kindLabel)
                    .font(.subheadline.weight(.medium))
                Text(notification.body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(notification.fireDate, format: .dateTime.month(.abbreviated).day().hour().minute())
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .listRowBackground(formColor)
    }
}

// MARK: - Previews

#Preview("Subscription") {
    NavigationStack {
        BillingItemDetailView(item: PreviewData.sampleItem)
    }
    .modelContainer(PreviewData.container)
}

#Preview("Credit card") {
    NavigationStack {
        BillingItemDetailView(item: PreviewData.sampleCreditCard)
    }
    .modelContainer(PreviewData.container)
}

#Preview("Credit card with stale amount") {
    NavigationStack {
        BillingItemDetailView(item: PreviewData.sampleCreditCardOutdatedBalance)
    }
    .modelContainer(PreviewData.container)
}
