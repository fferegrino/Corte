//
//  Color+Hex.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftUI
import UIKit

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }
        let length = hexSanitized.count
        let r, g, b, a: Double
        if length == 6 {
            r = Double((rgb & 0xFF0000) >> 16) / 255
            g = Double((rgb & 0x00FF00) >> 8) / 255
            b = Double(rgb & 0x0000FF) / 255
            a = 1
        } else if length == 8 {
            r = Double((rgb & 0xFF000000) >> 24) / 255
            g = Double((rgb & 0x00FF0000) >> 16) / 255
            b = Double((rgb & 0x0000FF00) >> 8) / 255
            a = Double(rgb & 0x000000FF) / 255
        } else {
            return nil
        }
        self.init(red: r, green: g, blue: b, opacity: a)
    }

    func toHex() -> String {
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }

    /// Returns a lighter version of the color by blending with white.
    /// - Parameter percentage: How much to lighten (0...1). Default 0.2.
    func lighter(by percentage: Double = 0.2) -> Color {
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        let factor = min(1, max(0, percentage))
        return Color(
            red: r + (1 - r) * factor,
            green: g + (1 - g) * factor,
            blue: b + (1 - b) * factor,
            opacity: Double(a)
        )
    }

    /// Returns a darker version of the color by blending with black.
    /// - Parameter percentage: How much to darken (0...1). Default 0.2.
    func darker(by percentage: Double = 0.2) -> Color {
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        let factor = min(1, max(0, percentage))
        return Color(
            red: r * (1 - factor),
            green: g * (1 - factor),
            blue: b * (1 - factor),
            opacity: Double(a)
        )
    }
}

enum BillingItemColors {
    /// (localization key, hex)
    static let palette: [(key: String, hex: String)] = [
        ("color.gainsboro", "#DCDCDC"),
        ("color.gray", "#7F8C8D"),
        ("color.red", "#E74C3C"),
        ("color.orange", "#E67E22"),
        ("color.amber", "#F39C12"),
        ("color.green", "#27AE60"),
        ("color.teal", "#16A085"),
        ("color.blue", "#3498DB"),
        ("color.purple", "#9B59B6"),
        ("color.pink", "#E91E8C"),
        ("color.slate", "#5D6D7E")
    ]

    static let defaultHex: String = "#DCDCDC"
}
