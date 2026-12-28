//
//  DialDateText.swift
//  HorlogeSolaire
//

import Foundation

/// Textes de date du cadran : nom du jour de la semaine et quantième.
/// Fonctions pures, appelables depuis n’importe quel contexte (y compris le rendu du `Canvas`).
nonisolated enum DialDateText {
    /// Nom complet du jour (1 = dimanche … 7 = samedi), dans la langue du système, avec majuscule initiale.
    static func weekdayName(_ weekday: Int) -> String {
        let names = Calendar.current.weekdaySymbols
        return names.indices.contains(weekday - 1) ? names[weekday - 1].localizedCapitalized : ""
    }

    /// Abréviation de trois lettres, sans point, dans la langue du système : « Tue », « mar ».
    static func shortWeekday(_ weekday: Int) -> String {
        let names = Calendar.current.weekdaySymbols
        guard names.indices.contains(weekday - 1) else { return "" }
        return String(names[weekday - 1].prefix(3))
    }

    /// « Tuesday 22 », « Tuesday » ou « 22 » ; nil si rien n’est demandé.
    static func line(weekday: Int?, day: Int?) -> String? {
        var parts: [String] = []
        if let weekday { parts.append(weekdayName(weekday)) }
        if let day { parts.append(String(day)) }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }
}
