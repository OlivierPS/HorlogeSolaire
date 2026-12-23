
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
}

/// Valeurs par défaut, partagées par l’écran principal et les futurs réglages.
enum PrefDefault {
    static let dayNight: DayNightStyle = .symbol
    static let dialBackground: DialBackground = .light
}
