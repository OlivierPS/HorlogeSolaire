//
//  DialPhase.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation

/// Version du cadran à afficher : « jour » ou « nuit ». Elle reflète le choix de l’utilisateur
/// (`NightStart`), sauf pour le cadran latin, où elle suit toujours le lever et le coucher.
public enum DialPhase: String, Sendable, Codable, Equatable {
    case day
    case night

    public var isDay: Bool { self == .day }

    /// Phase à l’instant de `state`. Nil sans latitude.
    /// - Cadran latin : toujours `ClockState.isDaytime` (l’heure latine est définie par le Soleil levé ou couché).
    /// - Autres cadrans : jour tant que l’altitude du Soleil est au moins `startsAt.thresholdDeg`.
    public static func resolve(state: ClockState, input: ClockInput, startsAt: NightStart) -> DialPhase? {
        guard let lat = input.latitudeDeg else { return nil }
        if input.style != .solar || startsAt == .sunriseSunset {
            guard let isDaytime = state.isDaytime else { return nil }
            return isDaytime ? .day : .night
        }
        let trueMin = floorMod(state.trueSeconds, 86_400) / 60
        let altitude = SolarGeometry.altitudeDeg(trueMin: trueMin, latDeg: lat, declRad: state.declRad)
        return altitude >= startsAt.thresholdDeg ? .day : .night
    }
}

extension DialKind {
    /// « Night starts at » est un réglage sauf pour le cadran latin, dont la nuit est celle du Soleil couché.
    public var allowsNightStartChoice: Bool {
        self != .latin
    }
}
