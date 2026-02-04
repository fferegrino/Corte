//
//  BillingItem.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import Foundation
import SwiftData
import SwiftUI

enum BillingItemType: String, CaseIterable, Identifiable {
    case creditCard = "creditCard"
    case subscription = "subscription"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .creditCard: return L10n.string("type.creditCard")
        case .subscription: return L10n.string("type.subscription")
        }
    }

    var systemImage: String {
        switch self {
        case .creditCard: return "creditcard"
        case .subscription: return "person.text.rectangle"
        }
    }
}

/// Top ~10 common currencies for optional amount. Default is derived from the device region.
enum BillingCurrency: String, CaseIterable, Identifiable {
    case usd = "USD"
    case eur = "EUR"
    case gbp = "GBP"
    case jpy = "JPY"
    case cad = "CAD"
    case aud = "AUD"
    case chf = "CHF"
    case cny = "CNY"
    case mxn = "MXN"
    case inr = "INR"

    var id: String { rawValue }

    /// Currency code for storage and display (e.g. "USD").
    var code: String { rawValue }

    /// Default currency for the device region; falls back to USD if region currency is not in the list.
    static var defaultForRegion: BillingCurrency {
        let regionCode = Locale.current.region?.identifier ?? "US"
        let localeCurrency = Locale.current.currency?.identifier ?? "USD"
        if let match = BillingCurrency.allCases.first(where: { $0.rawValue == localeCurrency }) {
            return match
        }
        switch regionCode.uppercased() {
        case "GB", "UK": return .gbp
        case "JP": return .jpy
        case "CA": return .cad
        case "AU": return .aud
        case "CH": return .chf
        case "CN": return .cny
        case "MX": return .mxn
        case "IN": return .inr
        case "AT", "BE", "DE", "ES", "FI", "FR", "IE", "IT", "NL", "PT", "EU": return .eur
        default: return .usd
        }
    }
}

enum BillingCategory: String, CaseIterable, Identifiable {
    case streaming = "Streaming"
    case membership = "Membership"
    case creditCard = "Credit Card"
    case utilities = "Utilities"
    case other = "Other"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .streaming: return L10n.string("category.streaming")
        case .membership: return L10n.string("category.membership")
        case .creditCard: return L10n.string("category.creditCard")
        case .utilities: return L10n.string("category.utilities")
        case .other: return L10n.string("category.other")
        }
    }
}

@Model
final class BillingItem {
    var itemType: String
    var name: String
    var category: String
    var colorHex: String
    var chargeDayOfMonth: Int
    var cutoffDayOfMonth: Int  // credit card only; 0 when subscription
    var paymentDeadlineDayOfMonth: Int  // credit card only; 0 when subscription
    var lastFourDigits: String?  // credit card only; optional, max 4 digits
    var amount: Double?  // optional money amount
    var currencyCode: String?  // optional, e.g. "USD"
    var amountLastUpdatedAt: Date?  // when amount was last changed (for stale hint on credit cards)
    /// nil = notifications off; 0 = same day; 1 = 1 day before; clamped 0–30.
    var notificationDaysBefore: Int?
    /// Stable unique ID for notifications and identity; set at creation, persists across saves.
    var stableId: UUID?

    init(
        itemType: BillingItemType,
        name: String,
        category: String,
        colorHex: String,
        chargeDayOfMonth: Int,
        cutoffDayOfMonth: Int = 0,
        paymentDeadlineDayOfMonth: Int = 0,
        lastFourDigits: String? = nil,
        amount: Double? = nil,
        currencyCode: String? = nil,
        amountLastUpdatedAt: Date? = nil,
        notificationDaysBefore: Int? = nil
    ) {
        self.itemType = itemType.rawValue
        self.name = name
        self.category = category
        self.colorHex = colorHex
        self.chargeDayOfMonth = min(31, max(1, chargeDayOfMonth))
        self.cutoffDayOfMonth = itemType == .creditCard ? min(31, max(0, cutoffDayOfMonth)) : 0
        self.paymentDeadlineDayOfMonth = itemType == .creditCard ? min(31, max(0, paymentDeadlineDayOfMonth)) : 0
        self.lastFourDigits = lastFourDigits.flatMap { s in
            let digits = s.filter(\.isNumber)
            return digits.isEmpty ? nil : String(digits.prefix(4))
        }
        self.amount = amount
        self.currencyCode = currencyCode
        self.amountLastUpdatedAt = amountLastUpdatedAt
        if let days = notificationDaysBefore {
            self.notificationDaysBefore = min(30, max(0, days))
        } else {
            self.notificationDaysBefore = nil
        }
        self.stableId = UUID()
    }

    var type: BillingItemType {
        get { BillingItemType(rawValue: itemType) ?? .subscription }
        set { itemType = newValue.rawValue }
    }

    var displayColor: Color {
        Color(hex: colorHex) ?? .accentColor
    }

    var isCreditCard: Bool {
        type == .creditCard
    }

    /// Days until the next charge day (from today).
    var daysUntilNextCharge: Int {
        let next = nextDate(forDayOfMonth: chargeDayOfMonth, from: Date())
        return daysFrom(Date(), to: next)
    }

    /// Localized "days to go" text (Today / Tomorrow / N days).
    var daysToGoDisplayText: String {
        switch daysUntilNextCharge {
        case 0: return L10n.string("daysToGo.today")
        case 1: return L10n.string("daysToGo.tomorrow")
        default: return L10n.format("daysToGo.format", daysUntilNextCharge)
        }
    }

    /// Optional currency as enum when code matches a known currency.
    var currency: BillingCurrency? {
        guard let code = currencyCode else { return nil }
        return BillingCurrency(rawValue: code)
    }

    /// Formatted amount with currency for display, or nil if amount/currency not set.
    var formattedAmount: String? {
        guard let amount = amount else { return nil }
        let code = currencyCode ?? BillingCurrency.defaultForRegion.rawValue
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount))
    }

    /// Start of the current billing cycle (for credit cards: last cutoff in the past; else last charge day).
    var currentCycleStartDate: Date {
        let cycleDay = isCreditCard && cutoffDayOfMonth > 0 ? cutoffDayOfMonth : chargeDayOfMonth
        return lastDate(forDayOfMonth: cycleDay, from: Date())
    }

    /// For credit cards with an amount: true if amount was last updated before the current cycle started (may be out of date).
    var isAmountPossiblyStale: Bool {
        guard isCreditCard, amount != nil, let updated = amountLastUpdatedAt else { return false }
        return updated < currentCycleStartDate
    }

    /// Short summary for list row: e.g. "Charge day 15" or "Cutoff 5, Due 20".
    var nextDueSummary: String {
        if isCreditCard, cutoffDayOfMonth > 0 || paymentDeadlineDayOfMonth > 0 {
            var parts: [String] = []
            if cutoffDayOfMonth > 0 { parts.append(L10n.format("summary.cutoff", cutoffDayOfMonth)) }
            if paymentDeadlineDayOfMonth > 0 { parts.append(L10n.format("summary.due", paymentDeadlineDayOfMonth)) }
            return parts.joined(separator: ", ")
        }
        return L10n.format("summary.chargeDay", chargeDayOfMonth)
    }
}

// MARK: - Stable identity

private enum PersistentIDEncoding {
    static let encoder: JSONEncoder = {
        var e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return e
    }()
}

extension BillingItem {
    /// Stable string identifier for this item (notifications, identity). Prefers stored UUID; falls back to encoded persistent ID for existing records that don't have one yet.
    var uniqueID: String {
        if let id = stableId { return id.uuidString }
        return (try? PersistentIDEncoding.encoder.encode(persistentModelID)).map { $0.base64EncodedString() } ?? "problem"
    }
}
