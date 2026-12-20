//
//  LatinHour+ DisplayName.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


extension LatinHour {
    /// Nom complet affiché, par exemple « Hora tertia noctis ».
    /// Complète `name` avec « Hora » et la période seulement s'ils manquent.
    public var fullName: String {
        var text = name
        if !text.lowercased().hasPrefix("hora") {
            text = "Hora " + text
        }
        if !text.lowercased().hasSuffix(period.rawValue) {
            text += " " + period.rawValue
        }
        return text
    }
}
