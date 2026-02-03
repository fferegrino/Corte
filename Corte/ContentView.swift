//
//  ContentView.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BillingItem.name) private var items: [BillingItem]
    @State private var showingAddSheet = false

    private var upcomingEvents: [BillingEvent] {
        upcomingBillingEvents(from: items, withinDayCount: 14)
    }

    var body: some View {
        NavigationSplitView {
            Group {
                if items.isEmpty {
                    EmptyBillingStateView(onAdd: { showingAddSheet = true })
                } else {
                    List {
                        if !upcomingEvents.isEmpty {
                            Section(L10n.string("section.upcoming")) {
                                ForEach(upcomingEvents) { event in
                                    UpcomingEventRowView(event: event)
                                }
                            }
                        }

                        Section(L10n.string("section.allItems")) {
                            ForEach(items, id: \.persistentModelID) { item in
                                NavigationLink {
                                    BillingItemDetailView(item: item)
                                } label: {
                                    BillingItemRowView(item: item)
                                }
                                .accessibilityLabel("\(item.name), \(item.category), \(item.nextDueSummary), \(L10n.string("daysToGo")) \(item.daysToGoDisplayText)")
                            }
                            .onDelete(perform: deleteItems)
                        }
                    }
                    .accessibilityLabel(L10n.string("billing.list.a11y"))
                }
            }
            .navigationTitle(L10n.string("billing.title"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                        .disabled(items.isEmpty)
                        .accessibilityLabel(L10n.string("editList"))
                }
                ToolbarItem {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Label(L10n.string("addItem"), systemImage: "plus")
                    }
                    .accessibilityLabel(L10n.string("addItem.a11y"))
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                BillingItemFormView(item: nil)
            }
        } detail: {
            Text(L10n.string("selectItem"))
                .foregroundStyle(.secondary)
        }
    }

    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(items[index])
            }
        }
    }
}

// MARK: - Supporting views

struct EmptyBillingStateView: View {
    var onAdd: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(L10n.string("empty.title"), systemImage: "creditcard.and.123")
        } description: {
            Text(L10n.string("empty.description"))
        } actions: {
            Button(L10n.string("addItem"), action: onAdd)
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
        .accessibilityLabel("\(event.itemName), \(event.kind.localizedLabel), \(event.date.formatted(date: .abbreviated, time: .omitted))")
    }
}

struct BillingItemRowView: View {
    let item: BillingItem

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(item.displayColor)
                .frame(width: 4, height: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.headline)
                Text(item.category)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(item.nextDueSummary)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if let formatted = item.formattedAmount {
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
                Text(L10n.string("daysToGo"))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Text(item.daysToGoDisplayText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Image(systemName: item.type.systemImage)
                .foregroundStyle(.secondary)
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
    EmptyBillingStateView(onAdd: {})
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
