//
//  TwilightLimit.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

/// Crépuscule le plus sombre affiché dans l’anneau (réglage « Up to »).
/// Les crépuscules s’affichent de façon cumulative jusqu’à cette limite.
public enum TwilightLimit: String, Sendable, Codable, CaseIterable, Equatable {
    /// Aucun crépuscule (« None »). Nommé ainsi pour éviter la confusion avec `Optional.none`.
    case noTwilight = "none"
    case civil
    case nautical
    case astronomical

    /// Altitude du Soleil (°) sous laquelle la limite s’arrête. Nil sans crépuscule.
    public var depthDeg: Double? {
        switch self {
        case .noTwilight: nil
        case .civil: -6
        case .nautical: -12
        case .astronomical: -18
        }
    }

    /// Vrai si la zone de crépuscule est comprise dans la limite.
    public func includes(_ zone: SkyZone) -> Bool {
        switch zone {
        case .civil: self != .noTwilight
        case .naut: self == .nautical || self == .astronomical
        case .astro: self == .astronomical
        case .gold, .day, .night: false
        }
    }
}
