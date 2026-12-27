
//
//  ClockPreferences.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

/// Clés des préférences enregistrées dans UserDefaults.
enum PrefKey {
    static let dial = "clock.dial"
    static let handStyle = "clock.handStyle"
    static let ringMode = "sky.ringMode"
    static let night = "sky.night"
    static let dayNight = "sky.dayNight"
    static let showGoldenHour = "sky.showGoldenHour"
    static let dialBackground = "look.dialBackground"
    static let zeroPosition = "look.zeroPosition"
    static let cycleHours = "look.cycleHours"
    static let blackBackground = "look.blackBackground"
    static let twoHands = "look.twoHands"

    // Version 2 : anneau du ciel et début de la nuit, par cadran. Clé effective : « <base>.<cadran> ».
    static let ringVisibility = "ring.mode"
    static let ringTransitionDuration = "ring.margin"
    static let ringGolden = "ring.golden"
    static let ringUpTo = "ring.upTo"
    static let nightStartsAt = "night.startsAt"
    static let skyZonesMigrationDone = "migration.skyZonesPerDial"
}

/// Valeurs par défaut, partagées par l’écran principal et les futurs réglages.
enum PrefDefault {
    static let dayNight: DayNightStyle = .symbol
    static let dialBackground: DialBackground = .light
}
