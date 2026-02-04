//
//  BillingItemFormView.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftData
import SwiftUI

struct BillingItemFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    var item: BillingItem?
    /// When adding a new item, if set the form opens with this type and the type picker is hidden.
    var initialItemType: BillingItemType? = nil

    @State private var itemType: BillingItemType = .subscription
    @State private var name: String = ""
    @State private var category: String = BillingCategory.other.rawValue
    @State private var colorHex: String = BillingItemColors.defaultHex
    @State private var chargeDayOfMonth: Int = 15
    @State private var cutoffDayOfMonth: Int = 1
    @State private var paymentDeadlineDayOfMonth: Int = 20
    @State private var lastFourDigits: String = ""
    @State private var lastFourDigitsWarning: Bool = false
    @State private var amountText: String = ""
    @State private var currencyCode: String = BillingCurrency.defaultForRegion
        .rawValue
    @State private var hasLoadedInitialState = false
    @State private var notificationDaysBefore: Int? = nil

    private var isEditing: Bool { item != nil }

    private static let notifyOptions: [(Int?, String)] = {
        let off = (nil as Int?, L10n.string("form.notify.off"))
        let sameDay = (0, L10n.string("form.notify.sameDay"))
        let days = (1...14).map {
            ($0, L10n.format("form.notify.daysBefore", $0))
        }
        return [off, sameDay] + days
    }()

    private var accentColor: Color {
        Color(hex: colorHex) ?? Color(hex: BillingItemColors.defaultHex)
            ?? .gray
    }

    private var tintColor: Color {
        colorScheme == .dark
            ? accentColor.lighter(by: BillingFormTheme.tintAmount)
            : accentColor.darker(by: BillingFormTheme.tintAmount)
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
        let formContent = Form {
            if !isEditing && initialItemType == nil {
                Section {
                    Picker(L10n.string("form.kind"), selection: $itemType) {
                        ForEach(BillingItemType.allCases) { type in
                            Label(
                                type.displayName,
                                systemImage: type.systemImage
                            )
                            .tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(formColor)
                } header: {
                    Text(L10n.string("section.type"))
                        .foregroundStyle(accentColor)
                }
            }

            Section {
                TextField(L10n.string("form.name"), text: $name)
                    .accessibilityLabel(L10n.string("form.name.a11y"))
                    .listRowBackground(formColor)
                if itemType != .creditCard {
                    Picker(L10n.string("form.category"), selection: $category) {
                        ForEach(BillingCategory.allCases) { cat in
                            Text(cat.localizedName).tag(cat.rawValue)
                        }
                    }
                    .accessibilityLabel(L10n.string("form.category"))
                    .listRowBackground(formColor)
                }

                HStack {
                    ColorPalettePicker(selection: $colorHex)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(L10n.string("form.color"))
                .listRowBackground(formColor)

                if itemType == .subscription {
                    Picker(
                        L10n.string("form.chargeDay"),
                        selection: $chargeDayOfMonth
                    ) {
                        ForEach(1...31, id: \.self) { day in
                            Text("\(day)").tag(day)
                        }
                    }
                    .accessibilityLabel(L10n.string("form.chargeDay.a11y"))
                    .listRowBackground(formColor)
                }

                if itemType == .creditCard {
                    TextField(
                        L10n.string("form.lastFourDigits"),
                        text: $lastFourDigits
                    )
                    .keyboardType(.numberPad)
                    .onChange(of: lastFourDigits) { _, newValue in
                        let digits = newValue.filter(\.isNumber)
                        if digits.count > 4 {
                            lastFourDigitsWarning = true
                            lastFourDigits = String(digits.prefix(4))
                        } else {
                            lastFourDigits = digits
                            lastFourDigitsWarning = false
                        }
                    }
                    .accessibilityLabel(L10n.string("form.lastFourDigits.a11y"))
                    .listRowBackground(formColor)
                    if lastFourDigitsWarning {
                        Text(L10n.string("form.lastFourDigits.warning"))
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .listRowBackground(formColor)
                    }
                    Picker(
                        L10n.string("form.cutoffDay"),
                        selection: $cutoffDayOfMonth
                    ) {
                        ForEach(1...31, id: \.self) { day in
                            Text("\(day)").tag(day)
                        }
                    }
                    .accessibilityLabel(L10n.string("form.cutoffDay.a11y"))
                    .listRowBackground(formColor)
                    Picker(
                        L10n.string("form.paymentDueDay"),
                        selection: $paymentDeadlineDayOfMonth
                    ) {
                        ForEach(1...31, id: \.self) { day in
                            Text("\(day)").tag(day)
                        }
                    }
                    .accessibilityLabel(L10n.string("form.paymentDueDay.a11y"))
                    .listRowBackground(formColor)

                }

                Picker(
                    L10n.string("form.notifyDaysBefore"),
                    selection: $notificationDaysBefore
                ) {
                    ForEach(
                        Array(Self.notifyOptions.enumerated()),
                        id: \.offset
                    ) { _, pair in
                        Text(pair.1).tag(pair.0 as Int?)
                    }
                }
                .accessibilityLabel(
                    itemType == .creditCard
                        ? L10n.string("form.notify.beforeCutoffDay")
                        : L10n.string("form.notify.beforeChargeDay")
                )
                .listRowBackground(formColor)
            } header: {
                Text(L10n.string("section.details"))
                    .foregroundStyle(accentColor)
            }

            Section {
                TextField(L10n.string("form.amount"), text: $amountText)
                    .keyboardType(.decimalPad)
                    .accessibilityLabel(L10n.string("form.amount.a11y"))
                    .listRowBackground(formColor)
                Picker(L10n.string("form.currency"), selection: $currencyCode) {
                    ForEach(BillingCurrency.allCases) { curr in
                        Text(curr.rawValue).tag(curr.rawValue)
                    }
                }
                .accessibilityLabel(L10n.string("form.currency.a11y"))
                .listRowBackground(formColor)
            } header: {
                Text(L10n.string("section.amount"))
                    .foregroundStyle(accentColor)
            } footer: {
                Text(L10n.string("form.amount.footer"))
            }

            //                Section {
            //                } header: {
            //                    Text(L10n.string("section.notifications"))
            //                        .foregroundStyle(accentColor)
            //                } footer: {
            //                    Text(itemType == .creditCard ? L10n.string("form.notify.beforeCutoffDay") : L10n.string("form.notify.beforeChargeDay"))
            //                }
        }
        .scrollContentBackground(.hidden)
        .background(backgroundColor)
        .navigationTitle(
            isEditing
                ? L10n.string("form.editTitle")
                : (itemType == .creditCard
                    ? L10n.string("form.newTitle.creditCard")
                    : L10n.string("form.newTitle.subscription"))
        )
        .onAppear {
            if item != nil {
                loadFromItem()
            } else if !hasLoadedInitialState {
                loadFromItem()
                hasLoadedInitialState = true
            }
        }
        .onChange(of: itemType) { _, newValue in
            if newValue == .creditCard {
                category = BillingCategory.creditCard.rawValue
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.string("cancel")) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.string("save")) { save() }
                    .disabled(
                        name.trimmingCharacters(in: .whitespacesAndNewlines)
                            .isEmpty
                    )
            }
        }
        .tint(tintColor)
        Group {
            if isEditing {
                formContent
            } else {
                NavigationStack {
                    formContent
                }
            }
        }
    }

    private func loadFromItem() {
        guard let item = item else {
            itemType = initialItemType ?? .subscription
            if itemType == .creditCard {
                category = BillingCategory.creditCard.rawValue
            } else {
                category = BillingCategory.other.rawValue
            }
            name = ""
            colorHex = BillingItemColors.defaultHex
            chargeDayOfMonth = 15
            cutoffDayOfMonth = 1
            paymentDeadlineDayOfMonth = 20
            lastFourDigits = ""
            lastFourDigitsWarning = false
            amountText = ""
            currencyCode = BillingCurrency.defaultForRegion.rawValue
            notificationDaysBefore = nil
            return
        }
        itemType = item.type
        name = item.name
        category =
            item.type == .creditCard
            ? BillingCategory.creditCard.rawValue : item.category
        colorHex = item.colorHex
        chargeDayOfMonth = item.chargeDayOfMonth
        cutoffDayOfMonth = item.cutoffDayOfMonth > 0 ? item.cutoffDayOfMonth : 1
        paymentDeadlineDayOfMonth =
            item.paymentDeadlineDayOfMonth > 0
            ? item.paymentDeadlineDayOfMonth : 20
        lastFourDigits = item.lastFourDigits ?? ""
        lastFourDigitsWarning = false
        if let a = item.amount {
            amountText = a == Double(Int(a)) ? "\(Int(a))" : "\(a)"
        } else {
            amountText = ""
        }
        currencyCode =
            item.currencyCode ?? BillingCurrency.defaultForRegion.rawValue
        notificationDaysBefore = item.notificationDaysBefore
    }

    private func save() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let savedLastFour =
            lastFourDigits.isEmpty ? nil : String(lastFourDigits.prefix(4))
        let parsedAmount = Double(
            amountText.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        let savedAmount = parsedAmount.map { $0 >= 0 ? $0 : nil } ?? nil
        let savedCurrency =
            amountText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? nil : currencyCode
        let savedCategory =
            itemType == .creditCard
            ? BillingCategory.creditCard.rawValue : category

        let savedNotifyDays = notificationDaysBefore.map { min(30, max(0, $0)) }
        var savedItem: BillingItem?
        if let existing = item {
            existing.itemType = itemType.rawValue
            existing.name = trimmedName
            existing.category = savedCategory
            existing.colorHex = colorHex
            existing.chargeDayOfMonth = min(31, max(1, chargeDayOfMonth))
            existing.cutoffDayOfMonth =
                itemType == .creditCard ? min(31, max(1, cutoffDayOfMonth)) : 0
            existing.paymentDeadlineDayOfMonth =
                itemType == .creditCard
                ? min(31, max(1, paymentDeadlineDayOfMonth)) : 0
            existing.lastFourDigits =
                itemType == .creditCard ? savedLastFour : nil
            let amountChanged = existing.amount != savedAmount
            existing.amount = savedAmount
            existing.currencyCode = savedCurrency
            existing.notificationDaysBefore = savedNotifyDays
            if savedAmount == nil {
                existing.amountLastUpdatedAt = nil
            } else if amountChanged {
                existing.amountLastUpdatedAt = Date()
            }
            savedItem = existing
        } else {
            let newItem = BillingItem(
                itemType: itemType,
                name: trimmedName,
                category: savedCategory,
                colorHex: colorHex,
                chargeDayOfMonth: chargeDayOfMonth,
                cutoffDayOfMonth: itemType == .creditCard
                    ? cutoffDayOfMonth : 0,
                paymentDeadlineDayOfMonth: itemType == .creditCard
                    ? paymentDeadlineDayOfMonth : 0,
                lastFourDigits: itemType == .creditCard ? savedLastFour : nil,
                amount: savedAmount,
                currencyCode: savedCurrency,
                amountLastUpdatedAt: savedAmount != nil ? Date() : nil,
                notificationDaysBefore: savedNotifyDays
            )
            modelContext.insert(newItem)
            savedItem = newItem
        }
        do {
            try modelContext.save()
        } catch {
            // Persistence may auto-save; ensure dismiss still happens
        }
        if let saved = savedItem {
            let descriptor = FetchDescriptor<BillingItem>(sortBy: [
                SortDescriptor(\.name)
            ])
            let allItems = (try? modelContext.fetch(descriptor)) ?? []
            Task {
                await BillingNotificationService.rescheduleNotifications(
                    for: saved,
                    allItems: allItems
                )
            }
        }
        DispatchQueue.main.async {
            dismiss()
        }
    }
}

struct ColorPalettePicker: View {
    @Binding var selection: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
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
                        .accessibilityAddTraits(
                            selection == entry.hex
                                ? [.isButton, .isSelected] : .isButton
                        )
                        .accessibilityLabel(
                            L10n.string(String.LocalizationValue(entry.key))
                        )
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("New item") {
    BillingItemFormView(item: nil)
        .modelContainer(PreviewData.container)
}

#Preview("Edit subscription") {
    BillingItemFormView(item: PreviewData.sampleItem)
        .modelContainer(PreviewData.container)
}

#Preview("Edit credit card") {
    BillingItemFormView(item: PreviewData.sampleCreditCard)
        .modelContainer(PreviewData.container)
}
