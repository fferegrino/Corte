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
        case .creditCard: return "Credit Card"
        case .subscription: return "Subscription"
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

    init(
        itemType: BillingItemType,
        name: String,
        category: String,
        colorHex: String,
        chargeDayOfMonth: Int,
        cutoffDayOfMonth: Int = 0,
        paymentDeadlineDayOfMonth: Int = 0
    ) {
        self.itemType = itemType.rawValue
        self.name = name
        self.category = category
        self.colorHex = colorHex
        self.chargeDayOfMonth = min(31, max(1, chargeDayOfMonth))
        self.cutoffDayOfMonth = itemType == .creditCard ? min(31, max(0, cutoffDayOfMonth)) : 0
        self.paymentDeadlineDayOfMonth = itemType == .creditCard ? min(31, max(0, paymentDeadlineDayOfMonth)) : 0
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

    /// Short summary for list row: e.g. "Charge day 15" or "Cutoff 5, Due 20".
    var nextDueSummary: String {
        if isCreditCard, cutoffDayOfMonth > 0 || paymentDeadlineDayOfMonth > 0 {
            var parts: [String] = []
            if cutoffDayOfMonth > 0 { parts.append("Cutoff \(cutoffDayOfMonth)") }
            if paymentDeadlineDayOfMonth > 0 { parts.append("Due \(paymentDeadlineDayOfMonth)") }
            return parts.joined(separator: ", ")
        }
        return "Charge day \(chargeDayOfMonth)"
    }
}
