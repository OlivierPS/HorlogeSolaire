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
    /// Autour du midi solaire (voir `SkyConditionCalculator.solarNoonHalfWindowMinutes`).
    case solarNoon
    case goldenHourEvening
    case civilDusk
    case nauticalDusk
    case astronomicalDusk
}

public enum SkyConditionCalculator {
    /// Demi-largeur, en minutes, de la fenêtre du midi solaire : la condition « Solar noon » dure de 7,5 minutes
    /// avant à 7,5 minutes après le midi vrai, soit un quart d’heure : de l’ordre du maximum de l’équation du temps,
    /// et indiscernable à l’œil.
    public static let solarNoonHalfWindowMinutes = 7.5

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

    /// Condition « toujours juste » : mêmes zones que l'anneau et la bande (`SkyZones`), la nuit
    /// commençant à −18°. Nil sans latitude.
    public static func condition(for state: ClockState, input: ClockInput) -> SkyCondition? {
        guard let lat = input.latitudeDeg else { return nil }
        let trueMin = state.trueSeconds / 60
        // Le midi solaire l’emporte sur toute zone du ciel, y compris en nuit polaire.
        if abs(trueMin - 720) <= solarNoonHalfWindowMinutes { return .solarNoon }
        let zone = SkyZones.zone(trueMin: trueMin, latDeg: lat, declRad: state.declRad)
        return condition(zone: zone, isMorning: trueMin < 720)
    }
}
