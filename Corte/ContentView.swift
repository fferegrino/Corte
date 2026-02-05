//
//  ContentView.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BillingItem.name) private var items: [BillingItem]
    /// When non-nil, the add-item sheet is presented for this type (credit card or subscription).
    @State private var addSheetType: BillingItemType?
    @State private var isSpendingBarExpanded = false
    /// When non-nil, navigation pushes to the detail view for this item (Hashable for navigationDestination).
    @State private var selectedItemId: PersistentIdentifier?

    /// Items ordered by next due date (closest deadline first).
    private var itemsSortedByDeadline: [BillingItem] {
        items.sorted { $0.daysUntilNextCharge < $1.daysUntilNextCharge }
    }

    /// Items that contribute to "monthly spending": subscriptions with amount, and credit cards with non-stale amount.
    private var itemsContributingToSpending:
        (subscriptions: [BillingItem], creditCards: [BillingItem])
    {
        let subs = items.filter { $0.type == .subscription && $0.amount != nil }
        let cards = items.filter {
            $0.isCreditCard && $0.amount != nil && !$0.isAmountPossiblyStale
        }
        return (subs, cards)
    }

    private var hasAnySpendingToShow: Bool {
        let (subs, cards) = itemsContributingToSpending
        return !subs.isEmpty || !cards.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    if items.isEmpty {
                        EmptyBillingStateView(onAddWithType: {
                            addSheetType = $0
                        })
                    } else {
                        ForEach(itemsSortedByDeadline) { item in
                            Button {
                                selectedItemId = item.persistentModelID
                            } label: {
                                BillingItemRowView(item: item)
                            }
                            .accessibilityLabel(
                                "\(item.name), \(item.category), \(item.nextDueSummary), \(L10n.string("daysToGo")) \(item.daysToGoDisplayText)"
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .toolbar {
                ToolbarItem {
                    Menu {
                        Button {
                            addSheetType = .subscription
                        } label: {
                            Label(
                                L10n.string("type.subscription"),
                                systemImage: BillingItemType.subscription
                                    .systemImage
                            )
                        }
                        Button {
                            addSheetType = .creditCard
                        } label: {
                            Label(
                                L10n.string("type.creditCard"),
                                systemImage: BillingItemType.creditCard
                                    .systemImage
                            )
                        }
                    } label: {
                        Label(L10n.string("addItem"), systemImage: "plus")
                    }
                    .accessibilityLabel(L10n.string("addItem.a11y"))
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if hasAnySpendingToShow {
                    MonthlySpendingBarView(
                        subscriptions: itemsContributingToSpending
                            .subscriptions,
                        creditCards: itemsContributingToSpending.creditCards,
                        isExpanded: $isSpendingBarExpanded
                    )
                }
            }
            .navigationDestination(item: $selectedItemId) { id in
                if let item = items.first(where: { $0.persistentModelID == id }) {
                    BillingItemDetailView(item: item)
                }
            }
            .sheet(item: $addSheetType) { type in
                BillingItemFormView(item: nil, initialItemType: type)
            }
            .onAppear {
                backfillStableIdsIfNeeded(items: items)
                Task {
                    await BillingNotificationService.scheduleNextMonthIfNeeded(items: items)
                }
            }
        }
        // NavigationSplitView {
        //     Group {
        //         if items.isEmpty {
        //             EmptyBillingStateView(onAddWithType: { addSheetType = $0 })
        //         } else {
        //             List {
        //                 ForEach(itemsSortedByDeadline, id: \.persistentModelID)
        //                 { item in
        //                     NavigationLink {
        //            } label: {
        //                Label(L10n.string("addItem"), systemImage: "plus")
        //            }
        //            .accessibilityLabel(L10n.string("addItem.a11y"))
        //                     } label: {
        //                         BillingItemRowView(item: item)
        //                     }
        //                     .listRowBackground(item.displayColor.opacity(0.28))
        //                     .listRowSeparator(.hidden)
        //                     .accessibilityLabel(
        //                         "\(item.name), \(item.category), \(item.nextDueSummary), \(L10n.string("daysToGo")) \(item.daysToGoDisplayText)"
        //                     )
        //                 }
        //                 .onDelete(perform: deleteItems)
        //             }
        //             .listSectionSpacing(.compact)
        //             .accessibilityLabel(L10n.string("billing.list.a11y"))
        //         }
        //     }
        //     .navigationTitle(L10n.string("billing.title"))
        //     .toolbar {
        //         ToolbarItem {
        //             Menu {
        //                 Button {
        //                     addSheetType = .subscription
        //                 } label: {
        //                     Label(L10n.string("type.subscription"), systemImage: BillingItemType.subscription.systemImage)
        //                 }
        //                 Button {
        //                     addSheetType = .creditCard
        //                 } label: {
        //                     Label(L10n.string("type.creditCard"), systemImage: BillingItemType.creditCard.systemImage)
        //                 }
        //             } label: {
        //                 Label(L10n.string("addItem"), systemImage: "plus")
        //             }
        //             .accessibilityLabel(L10n.string("addItem.a11y"))
        //         }
        //     }
        //     .sheet(item: $addSheetType) { type in
        //         BillingItemFormView(item: nil, initialItemType: type)
        //     }
        //     .onAppear {
        //         backfillStableIdsIfNeeded(items: items)
        //         Task {
        //             await BillingNotificationService.scheduleNextMonthIfNeeded(items: items)
        //         }
        //     }
        // } detail: {
        //     Text(L10n.string("selectItem"))
        //         .foregroundStyle(.secondary)
        // }
    }

    /// Assigns stableId to any item that doesn't have one (e.g. created before stableId existed), then saves.
    private func backfillStableIdsIfNeeded(items: [BillingItem]) {
        let needsId = items.filter { $0.stableId == nil }
        guard !needsId.isEmpty else { return }
        for item in needsId {
            item.stableId = UUID()
        }
        try? modelContext.save()
    }

    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            let sorted = itemsSortedByDeadline
            for index in offsets {
                let itemToDelete = sorted[index]
                BillingNotificationService.removePendingNotifications(
                    for: itemToDelete
                )
                modelContext.delete(itemToDelete)
            }
        }
    }
}

// MARK: - Supporting views

struct EmptyBillingStateView: View {
    var onAddWithType: (BillingItemType) -> Void

    var body: some View {
        ContentUnavailableView {
            Label(L10n.string("empty.title"), systemImage: "creditcard.and.123")
        } description: {
            Text(L10n.string("empty.description"))
        } actions: {
            Menu {
                Button {
                    onAddWithType(.subscription)
                } label: {
                    Label(
                        L10n.string("type.subscription"),
                        systemImage: BillingItemType.subscription.systemImage
                    )
                }
                Button {
                    onAddWithType(.creditCard)
                } label: {
                    Label(
                        L10n.string("type.creditCard"),
                        systemImage: BillingItemType.creditCard.systemImage
                    )
                }
            } label: {
                Text(L10n.string("addItem"))
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

struct UpcomingEventRowView: View {
    let event: BillingEvent

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: event.itemColorHex) ?? .accentColor)
                .frame(width: 4, height: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.itemName)
                    .font(.subheadline.weight(.medium))
                Text(event.kind.localizedLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(event.date, format: .dateTime.month(.abbreviated).day())
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(event.itemName), \(event.kind.localizedLabel), \(event.date.formatted(date: .abbreviated, time: .omitted))"
        )
    }
}

struct BillingItemRowView: View {
    let item: BillingItem
    @Environment(\.colorScheme) private var colorScheme

    /// Bolder when the deadline is closer.
    private var deadlineFontWeight: Font.Weight {
        switch item.daysUntilNextCharge {
        case 0..<3: return .bold
        case 3..<7: return .semibold
        case 7..<10: return .medium
        default: return .regular
        }
    }

    private var backgroundColor: Color {

        if colorScheme == .dark { return item.displayColor.darker(by: 0.7) }
        return item.displayColor
    }

    private var fontColor: Color {
        if colorScheme == .dark { return item.displayColor.lighter(by: 0.7) }
        return item.displayColor.darker(by: 0.7)
    }

    var body: some View {
        HStack(spacing: 10) {

            Image(systemName: item.type.systemImage)
                .foregroundStyle(fontColor)
            Text(item.name)
                .font(.headline)
                .foregroundColor(fontColor)
            Spacer()

            if let formatted = item.formattedAmount {
                VStack(alignment: .trailing, spacing: 4) {
                    Text(item.daysToGoDisplayText)
                        .font(.body.weight(deadlineFontWeight))
                        .foregroundStyle(fontColor)

                    HStack(spacing: 4) {
                        if item.isAmountPossiblyStale {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption2)
                                .foregroundStyle(fontColor)
                        }
                        Text(formatted)
                            .font(.caption)
                            .foregroundStyle(fontColor)
                    }
                }

            } else {
                Text(item.daysToGoDisplayText)
                    .font(.body.weight(deadlineFontWeight))
                    .foregroundStyle(fontColor)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundColor)
                .shadow(color: .black.opacity(0.12), radius: 4, x: 0, y: 2)
        )
    }
}

// MARK: - Monthly spending bar

struct MonthlySpendingBarView: View {
    let subscriptions: [BillingItem]
    let creditCards: [BillingItem]
    @Binding var isExpanded: Bool

    /// Total per currency: [currencyCode: amount].
    private func totalByCurrency(from items: [BillingItem]) -> [String: Double]
    {
        var result: [String: Double] = [:]
        let code = BillingCurrency.defaultForRegion.rawValue
        for item in items {
            guard let amount = item.amount else { continue }
            let key = item.currencyCode ?? code
            result[key, default: 0] += amount
        }
        return result
    }

    private var subscriptionTotalByCurrency: [String: Double] {
        totalByCurrency(from: subscriptions)
    }

    private var creditCardTotalByCurrency: [String: Double] {
        totalByCurrency(from: creditCards)
    }

    /// All currencies that appear in either subscriptions or credit cards, sorted.
    private var allCurrencies: [String] {
        let keys = Set(subscriptionTotalByCurrency.keys).union(
            creditCardTotalByCurrency.keys
        )
        return keys.sorted()
    }

    /// Single-line total text (e.g. "1,250.50 USD · 12.00 GBP").
    private func totalDisplayString(totals: [String: Double]) -> String {
        allCurrencies.compactMap { code in
            guard let value = totals[code], value > 0 else { return nil }
            return formatAmount(value, currencyCode: code)
        }.joined(separator: " · ")
    }

    private var overallTotalByCurrency: [String: Double] {
        var result: [String: Double] = [:]
        for code in allCurrencies {
            let sub = subscriptionTotalByCurrency[code] ?? 0
            let card = creditCardTotalByCurrency[code] ?? 0
            if sub + card > 0 {
                result[code] = sub + card
            }
        }
        return result
    }

    private var overallTotalDisplay: String {
        totalDisplayString(totals: overallTotalByCurrency)
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.string("spendingBar.title"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(overallTotalDisplay)
                            .font(.headline)
                    }
                    Spacer()
                    Image(
                        systemName: isExpanded ? "chevron.down" : "chevron.up"
                    )
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.string("spendingBar.title"))
            .accessibilityHint(L10n.string("spendingBar.tapToExpand"))

            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()

                    if !subscriptions.isEmpty {
                        HStack {
                            Label(
                                L10n.string("spendingBar.subscriptions"),
                                systemImage: BillingItemType.subscription
                                    .systemImage
                            )
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            Spacer()
                            Text(
                                totalDisplayString(
                                    totals: subscriptionTotalByCurrency
                                )
                            )
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        }
                    }

                    if !creditCards.isEmpty {
                        HStack {
                            Label(
                                L10n.string("spendingBar.creditCards"),
                                systemImage: BillingItemType.creditCard
                                    .systemImage
                            )
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            Spacer()
                            Text(
                                totalDisplayString(
                                    totals: creditCardTotalByCurrency
                                )
                            )
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(.bar)
    }
}

// MARK: - Previews

#Preview("With data") {
    ContentView()
        .modelContainer(PreviewData.container)
}

#Preview("Empty") {
    ContentView()
        .modelContainer(for: BillingItem.self, inMemory: true)
}

#Preview("Empty state") {
    EmptyBillingStateView(onAddWithType: { _ in })
}

#Preview("Upcoming row") {
    List {
        UpcomingEventRowView(event: PreviewData.sampleEvent)
    }
}

#Preview("Billing item row") {
    List {
        BillingItemRowView(item: PreviewData.sampleItem)
        BillingItemRowView(item: PreviewData.sampleCreditCard)
    }
}
