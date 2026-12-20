//
//  SkyCondition.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

/// État du ciel à un instant donné, du plus sombre au plus clair puis de nouveau au plus sombre.
public enum SkyCondition: String, CaseIterable, Sendable, Equatable {
    case night
    case astronomicalDawn
    case nauticalDawn
    case civilDawn
    case goldenHourMorning
    case day
    case goldenHourEvening
    case civilDusk
    case nauticalDusk
    case astronomicalDusk
}

public enum SkyConditionCalculator {
    /// Traduit une zone du ciel en condition, selon que le Soleil monte (matin) ou descend (soir).
    public static func condition(zone: SkyZone, isMorning: Bool) -> SkyCondition {
        switch zone {
        case .night: .night
        case .astro: isMorning ? .astronomicalDawn : .astronomicalDusk
        case .naut: isMorning ? .nauticalDawn : .nauticalDusk
        case .civil: isMorning ? .civilDawn : .civilDusk
        case .gold: isMorning ? .goldenHourMorning : .goldenHourEvening
        case .day: .day
        }
    }

    /// Condition « toujours juste » : mêmes seuils que l'anneau (SkyZones), mais la nuit commence
    /// toujours à −18°, quel que soit le réglage de l'utilisateur. Nil sans latitude.
    public static func condition(for state: ClockState, input: ClockInput) -> SkyCondition? {
        guard let lat = input.latitudeDeg else { return nil }
        let trueMin = state.trueSeconds / 60
        let zone = SkyZones.zone(trueMin: trueMin, latDeg: lat, declRad: state.declRad, night: .astro)
        return condition(zone: zone, isMorning: trueMin < 720)
    }
}
