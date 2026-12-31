
//
//  ClockPreferences.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

/// Clés des préférences enregistrées dans UserDefaults.
enum PrefKey {
    static let handStyle = "clock.handStyle"
    static let dayNight = "sky.dayNight"
    static let dialBackground = "look.dialBackground"
    static let zeroPosition = "look.zeroPosition"
    static let cycleHours = "look.cycleHours"
    static let blackBackground = "look.blackBackground"
    static let twoHands = "look.twoHands"

    // Anneau du ciel et début de la nuit, par slot. Clé effective : « <base>.<identifiant du slot> ».
    static let ringVisibility = "ring.mode"
    static let ringTransitionDuration = "ring.margin"
    static let ringGolden = "ring.golden"
    static let ringUpTo = "ring.upTo"
    static let nightStartsAt = "night.startsAt"
}

/// Valeurs par défaut des réglages d’apparence d’un slot.
enum PrefDefault {
    static let dayNight: DayNightStyle = .symbol
    static let dialBackground: DialBackground = .light
}
