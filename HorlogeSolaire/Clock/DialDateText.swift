//
//  DialDateText.swift
//  HorlogeSolaire
//

import Foundation

/// Textes de date du cadran : jour de la semaine abrégé et quantième.
/// Fonctions pures, appelables depuis n’importe quel contexte (y compris le rendu du `Canvas`).
nonisolated enum DialDateText {
    /// Jour de la semaine abrégé, dans la langue du système (1 = dimanche … 7 = samedi).
    static func shortWeekday(_ weekday: Int) -> String {
        let symbols = Calendar.current.shortWeekdaySymbols
        return symbols.indices.contains(weekday - 1) ? symbols[weekday - 1] : ""
    }

    /// « Tue 22 », « Tue » ou « 22 » ; nil si rien n’est demandé.
    static func line(weekday: Int?, day: Int?) -> String? {
        var parts: [String] = []
        if let weekday { parts.append(shortWeekday(weekday)) }
        if let day { parts.append(String(day)) }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }
}
