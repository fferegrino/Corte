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
        case .subscription: return "repeat"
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

    init(
        itemType: BillingItemType,
        name: String,
        category: String,
        colorHex: String,
        chargeDayOfMonth: Int,
        cutoffDayOfMonth: Int = 0,
        paymentDeadlineDayOfMonth: Int = 0,
        lastFourDigits: String? = nil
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
