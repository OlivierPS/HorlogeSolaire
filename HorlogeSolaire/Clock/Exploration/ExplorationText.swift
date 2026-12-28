//
//  ExplorationText.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


//
//  ExplorationText.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//

import Foundation

/// Textes affichés sous l’horloge pendant une exploration.
enum ExplorationText {
    /// Date et heure légale d’un instant, lues dans le fuseau du lieu affiché, au format des réglages régionaux.
    /// Sans l’heure quand `withTime` est faux.
    static func line(_ instant: Date, in timeZone: TimeZone, withTime: Bool) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = withTime ? .medium : .none
        return formatter.string(from: instant)
    }
}
