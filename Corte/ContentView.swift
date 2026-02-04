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

    /// Items ordered by next due date (closest deadline first).
    private var itemsSortedByDeadline: [BillingItem] {
        items.sorted { $0.daysUntilNextCharge < $1.daysUntilNextCharge }
    }

    var body: some View {
        NavigationSplitView {
            Group {
                if items.isEmpty {
                    EmptyBillingStateView(onAddWithType: { addSheetType = $0 })
                } else {
                    List {
                        ForEach(itemsSortedByDeadline, id: \.persistentModelID)
                        { item in
                            NavigationLink {
                                BillingItemDetailView(item: item)
                            } label: {
                                BillingItemRowView(item: item)
                            }
                            .listRowBackground(item.displayColor.opacity(0.28))
                            .listRowSeparator(.hidden)
                            .accessibilityLabel(
                                "\(item.name), \(item.category), \(item.nextDueSummary), \(L10n.string("daysToGo")) \(item.daysToGoDisplayText)"
                            )
                        }
                        .onDelete(perform: deleteItems)
                    }
                    .listSectionSpacing(.compact)
                    .accessibilityLabel(L10n.string("billing.list.a11y"))
                }
            }
            .navigationTitle(L10n.string("billing.title"))
            .toolbar {
                ToolbarItem {
                    Menu {
                        Button {
                            addSheetType = .subscription
                        } label: {
                            Label(L10n.string("type.subscription"), systemImage: BillingItemType.subscription.systemImage)
                        }
                        Button {
                            addSheetType = .creditCard
                        } label: {
                            Label(L10n.string("type.creditCard"), systemImage: BillingItemType.creditCard.systemImage)
                        }
                    } label: {
                        Label(L10n.string("addItem"), systemImage: "plus")
                    }
                    .accessibilityLabel(L10n.string("addItem.a11y"))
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
        } detail: {
            Text(L10n.string("selectItem"))
                .foregroundStyle(.secondary)
        }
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
                BillingNotificationService.removePendingNotifications(for: itemToDelete)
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
                    Label(L10n.string("type.subscription"), systemImage: BillingItemType.subscription.systemImage)
                }
                Button {
                    onAddWithType(.creditCard)
                } label: {
                    Label(L10n.string("type.creditCard"), systemImage: BillingItemType.creditCard.systemImage)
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

    /// Bolder when the deadline is closer.
    private var deadlineFontWeight: Font.Weight {
        switch item.daysUntilNextCharge {
        case 0..<3: return .bold
        case 3..<7: return .semibold
        case 7..<10: return .medium
        default: return .regular
        }
    }

    var body: some View {
        HStack(spacing: 10) {

            Image(systemName: item.type.systemImage)
                .foregroundStyle(item.displayColor)
            Text(item.name)
                .font(.headline)
            Spacer()

            if let formatted = item.formattedAmount {
                VStack(alignment: .trailing, spacing: 4) {
                    Text(item.daysToGoDisplayText)
                        .font(.subheadline.weight(deadlineFontWeight))
                        .foregroundStyle(.secondary)

                    HStack(spacing: 4) {
                        if item.isAmountPossiblyStale {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                        Text(formatted)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

            } else {
                Text(item.daysToGoDisplayText)
                    .font(.subheadline.weight(deadlineFontWeight))
                    .foregroundStyle(.secondary)
            }
        }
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
