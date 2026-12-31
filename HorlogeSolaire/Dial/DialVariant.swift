//
//  DialVariant.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

/// La variante d’un cadran : jour ou nuit. Le moteur la décide une fois par image ; chaque design en tire ses propres
/// couleurs (un design sans variante nuit dessine la même chose dans les deux cas).
nonisolated enum DialVariant: Sendable {
    case day
    case night

    /// La nuit seulement avec l’indicateur « Background » et le Soleil couché. Sans latitude (`isDaytime == nil`),
    /// le jour est supposé.
    static func resolve(dayNight: DayNightStyle, isDaytime: Bool?) -> DialVariant {
        dayNight == .background && isDaytime == false ? .night : .day
    }
}
