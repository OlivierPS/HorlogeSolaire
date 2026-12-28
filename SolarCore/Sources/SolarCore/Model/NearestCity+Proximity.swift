//
//  NearestCity+Proximity.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import Foundation

/// Pourquoi une ville de la base peut, ou non, tenir lieu de la position donnée.
public enum CityProximity: Equatable, Sendable {
    /// Assez proche pour reprendre la ville (nom, coordonnées, fuseau).
    case nearby
    /// À plus de `NearestCity.maxNearbyDistanceKm` : la distance dit tout.
    case tooFar(km: Double)
    /// Distance acceptable, mais le temps solaire de la ville diffère trop de celui de la position
    /// (écart de longitude : 4 minutes par degré).
    case solarTimeDiffers(minutes: Double)
}

extension NearestCity {
    /// Distance maximale d’une ville « proche ».
    public static let maxNearbyDistanceKm = 150.0
    /// Écart maximal de temps solaire d’une ville « proche » (exclu : 2,0 minutes n’est plus proche).
    public static let maxNearbySolarMinutes = 2.0

    /// Écart de temps solaire, en minutes, entre la ville et une longitude (4 minutes par degré).
    public func solarMinutesDifference(longitudeDeg: Double) -> Double {
        var delta = abs(city.longitudeDeg - longitudeDeg)
        if delta > 180 { delta = 360 - delta }
        return delta * 4
    }

    /// Verdict pour une position de longitude donnée. La distance prime : si la ville est trop loin,
    /// c’est ce que dit le verdict, même si l’écart de temps solaire est aussi trop grand.
    public func proximity(longitudeDeg: Double) -> CityProximity {
        if distanceKm > Self.maxNearbyDistanceKm { return .tooFar(km: distanceKm) }
        let minutes = solarMinutesDifference(longitudeDeg: longitudeDeg)
        if minutes >= Self.maxNearbySolarMinutes { return .solarTimeDiffers(minutes: minutes) }
        return .nearby
    }

    public func isNearby(longitudeDeg: Double) -> Bool {
        proximity(longitudeDeg: longitudeDeg) == .nearby
    }
}
