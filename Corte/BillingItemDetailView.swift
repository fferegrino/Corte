//
//  BillingItemDetailView.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftUI
import SwiftData
import Foundation
import SwiftData

struct BillingItemDetailView: View {
    @Environment(\.colorScheme) private var colorScheme
    let item: BillingItem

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
        }
        .scrollContentBackground(.hidden)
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
