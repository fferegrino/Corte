//
//  L10n.swift
//  Corte
//
//  Created by Antonio Feregrino on 02/02/2026.
//

import Foundation

enum L10n {
    static func string(_ key: String.LocalizationValue) -> String {
        String(localized: key)
    }

    /// Use for format strings with %d placeholders (e.g. "Charge day %d", "Cutoff %d, Due %d").
    static func format(_ key: String.LocalizationValue, _ values: CVarArg...) -> String {
        String(format: String(localized: key), locale: Locale.current, arguments: values)
    }
}
