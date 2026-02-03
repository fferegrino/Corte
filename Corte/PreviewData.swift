//
//  PreviewData.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftData
import SwiftUI

enum PreviewData {
    /// In-memory container with sample billing items for previews.
    static var container: ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: BillingItem.self, configurations: config)
        let context = ModelContext(container)

        let items: [BillingItem] = [
            BillingItem(
                itemType: .creditCard,
                name: "Main Card",
                category: BillingCategory.creditCard.rawValue,
                colorHex: "#3498DB",
                chargeDayOfMonth: 15,
                cutoffDayOfMonth: 5,
                paymentDeadlineDayOfMonth: 20
            ),
            BillingItem(
                itemType: .creditCard,
                name: "Backup Card",
                category: BillingCategory.creditCard.rawValue,
                colorHex: "#9B59B6",
                chargeDayOfMonth: 1,
                cutoffDayOfMonth: 18,
                paymentDeadlineDayOfMonth: 25
            ),
            BillingItem(
                itemType: .creditCard,
                name: "Card with old balance",
                category: BillingCategory.creditCard.rawValue,
                colorHex: "#E74C3C",
                chargeDayOfMonth: 10,
                cutoffDayOfMonth: 5,
                paymentDeadlineDayOfMonth: 22,
                amount: 1250.50,
                currencyCode: "USD",
                amountLastUpdatedAt: Calendar.current.date(byAdding: .month, value: -2, to: Date())
            ),
            BillingItem(
                itemType: .subscription,
                name: "Netflix",
                category: BillingCategory.streaming.rawValue,
                colorHex: "#E50914",
                chargeDayOfMonth: 12,
                amount: 12.0,
                currencyCode: "GBP"
            ),
            BillingItem(
                itemType: .subscription,
                name: "Spotify",
                category: BillingCategory.streaming.rawValue,
                colorHex: "#1DB954",
                chargeDayOfMonth: 28
            ),
            BillingItem(
                itemType: .subscription,
                name: "Gym",
                category: BillingCategory.membership.rawValue,
                colorHex: "#E67E22",
                chargeDayOfMonth: 1
            ),
        ]

        for item in items {
            context.insert(item)
        }
        try? context.save()
        return container
    }

    /// Single sample billing item (subscription).
    static var sampleItem: BillingItem {
        BillingItem(
            itemType: .subscription,
            name: "Netflix",
            category: BillingCategory.streaming.rawValue,
            colorHex: "#E50914",
            chargeDayOfMonth: 15,
            amount: 100,
            currencyCode: "MXN"
        )
    }

    /// Single sample billing item (credit card).
    static var sampleCreditCard: BillingItem {
        BillingItem(
            itemType: .creditCard,
            name: "Main Card",
            category: BillingCategory.creditCard.rawValue,
            colorHex: "#3498DB",
            chargeDayOfMonth: 15,
            cutoffDayOfMonth: 5,
            paymentDeadlineDayOfMonth: 20
        )
    }

    /// Credit card with amount last updated 2 months ago (shows stale balance warning).
    static var sampleCreditCardOutdatedBalance: BillingItem {
        BillingItem(
            itemType: .creditCard,
            name: "Card with old balance",
            category: BillingCategory.creditCard.rawValue,
            colorHex: "#E74C3C",
            chargeDayOfMonth: 10,
            cutoffDayOfMonth: 5,
            paymentDeadlineDayOfMonth: 22,
            amount: 1250.50,
            currencyCode: "USD",
            amountLastUpdatedAt: Calendar.current.date(byAdding: .month, value: -2, to: Date())
        )
    }

    /// Sample upcoming event for row preview.
    static var sampleEvent: BillingEvent {
        BillingEvent(
            id: "preview-netflix-charge",
            date: Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date(),
            kind: .charge,
            itemName: "Netflix",
            itemColorHex: "#E50914"
        )
    }
}
