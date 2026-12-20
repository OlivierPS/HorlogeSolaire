//
//  SolarGeometry.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public enum SolarGeometry {
    private static let rad = Double.pi / 180

    /// Altitude du Soleil (degrés) à une heure solaire vraie donnée (minutes ; 720 = midi vrai).
    public static func altitudeDeg(trueMin: Double, latDeg: Double, declRad: Double) -> Double {
        let h = (trueMin - 720) / 4 * rad
        let s = sin(latDeg * rad) * sin(declRad)
            + cos(latDeg * rad) * cos(declRad) * cos(h)
        return asin(max(-1, min(1, s))) / rad
    }

    /// Angle horaire (degrés) auquel le Soleil atteint une altitude donnée.
    /// 0 = jamais atteinte ; 180 = toujours dépassée.
    public static func hourAngleDeg(altDeg: Double, latDeg: Double, declRad: Double) -> Double {
        let c = (sin(altDeg * rad) - sin(latDeg * rad) * sin(declRad))
            / (cos(latDeg * rad) * cos(declRad))
        if c >= 1 { return 0 }
        if c <= -1 { return 180 }
        return acos(c) / rad
    }
}
