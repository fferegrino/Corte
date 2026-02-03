//
//  BillingFormTheme.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import SwiftUI

/// Shared theme constants for billing item form and detail views (background, row, and tint amounts).
enum BillingFormTheme {
    /// Amount to lighten/darken the accent for list row backgrounds (0–1).
    static var formOpacity: Double = 0.8
    /// Amount to lighten/darken the accent for the full-screen background (0–1).
    static var backgroundOpacity: Double = 0.99
    /// Amount used for tint color (e.g. controls) in light/dark mode (0–1).
    static var tintAmount: Double = 0.5
}
