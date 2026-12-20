//
//  GeoDistance.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import Foundation

public enum GeoDistance {
    public static let earthRadiusKm = 6371.0088

    /// Distance sur la sphère entre deux points (haversine), en kilomètres.
    public static func kilometers(fromLatitudeDeg lat1: Double, longitudeDeg lon1: Double,
                                  toLatitudeDeg lat2: Double, longitudeDeg lon2: Double) -> Double {
        let phi1 = lat1 * .pi / 180
        let phi2 = lat2 * .pi / 180
        let deltaPhi = phi2 - phi1
        let deltaLambda = (lon2 - lon1) * .pi / 180
        let a = sin(deltaPhi / 2) * sin(deltaPhi / 2)
            + cos(phi1) * cos(phi2) * sin(deltaLambda / 2) * sin(deltaLambda / 2)
        return 2 * earthRadiusKm * asin(min(1, sqrt(a)))
    }
}
