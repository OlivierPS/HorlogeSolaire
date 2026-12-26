//
//  NightStart.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

/// Quand la nuit commence pour l’indicateur jour/nuit (réglage « Night starts at »).
/// Symétrique : le matin, le jour commence quand le Soleil repasse au-dessus du même seuil.
/// Ce réglage n’agit ni sur l’anneau du ciel ni sur `ClockState.isDaytime`.
public enum NightStart: String, Sendable, Codable, CaseIterable, Equatable {
    /// Au lever et au coucher du Soleil (horizon géométrique, comme `ClockState.isDaytime`).
    case sunriseSunset
    /// À la fin du crépuscule civil (−6°).
    case civil
    /// À la fin du crépuscule nautique (−12°).
    case nautical
    /// À la fin du crépuscule astronomique (−18°).
    case astronomical

    /// Altitude du Soleil (°) sous laquelle la nuit commence.
    public var thresholdDeg: Double {
        switch self {
        case .sunriseSunset: SolarConstants.horizonDeg
        case .civil: -6
        case .nautical: -12
        case .astronomical: -18
        }
    }
}
