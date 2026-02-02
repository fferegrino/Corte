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
                            Section("Upcoming") {
                                ForEach(upcomingEvents) { event in
                                    UpcomingEventRowView(event: event)
                                }
                            }
                        }

                        Section("All items") {
                            ForEach(items, id: \.persistentModelID) { item in
                                NavigationLink {
                                    BillingItemFormView(item: item)
                                } label: {
                                    BillingItemRowView(item: item)
                                }
                                .accessibilityLabel("\(item.name), \(item.category), \(item.nextDueSummary)")
                            }
                            .onDelete(perform: deleteItems)
                        }
                    }
                    .accessibilityLabel("Billing items list")
                }
            }
            .navigationTitle("Billing")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                        .disabled(items.isEmpty)
                        .accessibilityLabel("Edit list")
                }
                ToolbarItem {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Label("Add Item", systemImage: "plus")
                    }
                    .accessibilityLabel("Add billing item")
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                BillingItemFormView(item: nil)
            }
        } detail: {
            Text("Select an item")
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
            Label("No Billing Items", systemImage: "creditcard.and.123")
        } description: {
            Text("Add credit cards and subscriptions to track charge days, cutoffs, and payment deadlines.")
        } actions: {
            Button("Add Item", action: onAdd)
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
                Text(event.kind.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(event.date, format: .dateTime.month(.abbreviated).day())
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(event.itemName), \(event.kind.rawValue), \(event.date.formatted(date: .abbreviated, time: .omitted))")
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
