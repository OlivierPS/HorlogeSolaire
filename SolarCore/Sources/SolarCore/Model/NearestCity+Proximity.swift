//
//  NearestCity+Proximity.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import Foundation

extension NearestCity {
    /// En dessous de cette distance (incluse), la ville tient lieu du lieu : l’app en reprend le nom sans
    /// rien demander. Au-delà, l’utilisateur décide, informé de la distance et de l’écart de temps solaire.
    public static let exactDistanceKm = 5.0

    public var isExact: Bool { distanceKm <= Self.exactDistanceKm }

    /// Écart de temps solaire, en minutes, entre la ville et une longitude (4 minutes par degré).
    public func solarMinutesDifference(longitudeDeg: Double) -> Double {
        var delta = abs(city.longitudeDeg - longitudeDeg)
        if delta > 180 { delta = 360 - delta }
        return delta * 4
    }
}
