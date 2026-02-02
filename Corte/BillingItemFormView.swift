//
//  BillingItemFormView.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftUI
import SwiftData

struct BillingItemFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    var item: BillingItem?

    @State private var itemType: BillingItemType = .subscription
    @State private var name: String = ""
    @State private var category: String = BillingCategory.other.rawValue
    @State private var colorHex: String = BillingItemColors.defaultHex
    @State private var chargeDayOfMonth: Int = 15
    @State private var cutoffDayOfMonth: Int = 1
    @State private var paymentDeadlineDayOfMonth: Int = 20

    private var isEditing: Bool { item != nil }

    var body: some View {
        NavigationStack {
            Form {
                if !isEditing {
                    Section("Type") {
                        Picker("Kind", selection: $itemType) {
                            ForEach(BillingItemType.allCases) { type in
                                Label(type.displayName, systemImage: type.systemImage)
                                    .tag(type)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                Section("Details") {
                    TextField("Name", text: $name)
                        .accessibilityLabel("Item name")
                    Picker("Category", selection: $category) {
                        ForEach(BillingCategory.allCases) { cat in
                            Text(cat.rawValue).tag(cat.rawValue)
                        }
                    }
                    .accessibilityLabel("Category")

                    HStack {
                        Text("Color")
                        Spacer()
                        ColorPalettePicker(selection: $colorHex)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Color")

                    Picker("Charge day", selection: $chargeDayOfMonth) {
                        ForEach(1...31, id: \.self) { day in
                            Text("\(day)").tag(day)
                        }
                    }
                    .accessibilityLabel("Charge day of month")
                }

                if itemType == .creditCard {
                    Section("Credit card") {
                        Picker("Cutoff day", selection: $cutoffDayOfMonth) {
                            ForEach(1...31, id: \.self) { day in
                                Text("\(day)").tag(day)
                            }
                        }
                        .accessibilityLabel("Billing cycle cutoff day")
                        Picker("Payment due day", selection: $paymentDeadlineDayOfMonth) {
                            ForEach(1...31, id: \.self) { day in
                                Text("\(day)").tag(day)
                            }
                        }
                        .accessibilityLabel("Payment deadline day")
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Item" : "New Item")
            .onAppear { loadFromItem() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func loadFromItem() {
        guard let item = item else {
            itemType = .subscription
            name = ""
            category = BillingCategory.other.rawValue
            colorHex = BillingItemColors.defaultHex
            chargeDayOfMonth = 15
            cutoffDayOfMonth = 1
            paymentDeadlineDayOfMonth = 20
            return
        }
        itemType = item.type
        name = item.name
        category = item.category
        colorHex = item.colorHex
        chargeDayOfMonth = item.chargeDayOfMonth
        cutoffDayOfMonth = item.cutoffDayOfMonth > 0 ? item.cutoffDayOfMonth : 1
        paymentDeadlineDayOfMonth = item.paymentDeadlineDayOfMonth > 0 ? item.paymentDeadlineDayOfMonth : 20
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        if let existing = item {
            existing.itemType = itemType.rawValue
            existing.name = trimmedName
            existing.category = category
            existing.colorHex = colorHex
            existing.chargeDayOfMonth = min(31, max(1, chargeDayOfMonth))
            existing.cutoffDayOfMonth = itemType == .creditCard ? min(31, max(1, cutoffDayOfMonth)) : 0
            existing.paymentDeadlineDayOfMonth = itemType == .creditCard ? min(31, max(1, paymentDeadlineDayOfMonth)) : 0
        } else {
            let newItem = BillingItem(
                itemType: itemType,
                name: trimmedName,
                category: category,
                colorHex: colorHex,
                chargeDayOfMonth: chargeDayOfMonth,
                cutoffDayOfMonth: itemType == .creditCard ? cutoffDayOfMonth : 0,
                paymentDeadlineDayOfMonth: itemType == .creditCard ? paymentDeadlineDayOfMonth : 0
            )
            modelContext.insert(newItem)
        }
        dismiss()
    }
}

struct ColorPalettePicker: View {
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 10) {
            ForEach(BillingItemColors.palette, id: \.hex) { entry in
                Circle()
                    .fill(Color(hex: entry.hex) ?? .gray)
                    .frame(width: 28, height: 28)
                    .overlay {
                        if selection == entry.hex {
                            Circle()
                                .strokeBorder(.primary, lineWidth: 2)
                        }
                    }
                    .onTapGesture { selection = entry.hex }
                    .accessibilityAddTraits(selection == entry.hex ? [.isButton, .isSelected] : .isButton)
                    .accessibilityLabel(entry.name)
            }
        }
    }
}
