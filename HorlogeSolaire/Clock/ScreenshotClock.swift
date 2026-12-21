//
//  ScreenshotClock.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import Foundation

/// Outil transitoire pour les captures d’écran : fige l’horloge à un instant donné.
/// Actif uniquement en configuration Debug. En Release, `instant` vaut toujours nil.
enum ScreenshotClock {
    #if DEBUG
    /// Lu depuis l’argument de lancement `-ScreenshotInstant <ISO 8601 avec fuseau>`.
    static let instant: Date? = {
        guard let text = UserDefaults.standard.string(forKey: "ScreenshotInstant") else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: text)
    }()
    #else
    static let instant: Date? = nil
    #endif

    static func apply(_ live: Date) -> Date { instant ?? live }
}
