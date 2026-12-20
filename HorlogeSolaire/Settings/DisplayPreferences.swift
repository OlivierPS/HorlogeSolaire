//
//  DisplayPreferences.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

/// Clés des affichages complémentaires optionnels, enregistrées dans UserDefaults.
/// Toutes les valeurs par défaut sont `false` (affichage principal le plus sobre).
enum DisplayKey {
    static let showDescription = "display.showDescription"
    static let showReadout = "display.showReadout"
    static let showCondition = "display.showCondition"
    static let showPlace = "display.showPlace"
    static let showSkyStrip = "display.showSkyStrip"
    static let keepAwake = "display.keepAwake"
}
