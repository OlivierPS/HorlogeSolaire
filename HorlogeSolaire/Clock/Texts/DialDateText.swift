//
//  DialDateText.swift
//  HorlogeSolaire
//

import Foundation

/// Textes de date du cadran : nom du jour de la semaine et quantième.
/// Fonctions pures, appelables depuis n’importe quel contexte (y compris le rendu du `Canvas`).
nonisolated enum DialDateText {
    /// Abréviation de trois lettres, sans point, dans la langue du système : « Tue », « mar ».
    static func shortWeekday(_ weekday: Int) -> String {
        let names = Calendar.current.weekdaySymbols
        guard names.indices.contains(weekday - 1) else { return "" }
        return String(names[weekday - 1].prefix(3))
    }
}
