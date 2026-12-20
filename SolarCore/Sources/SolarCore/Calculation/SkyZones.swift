//
//  SkyZones.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public enum SkyZones {
    public static func zone(trueMin: Double, latDeg: Double, declRad: Double,
                            night: NightSetting) -> SkyZone {
        let t = (fmod(trueMin, 1440) + 1440).truncatingRemainder(dividingBy: 1440)
        let a = SolarGeometry.altitudeDeg(trueMin: t, latDeg: latDeg, declRad: declRad)
        if a < night.thresholdDeg { return .night }
        if a < -12 { return .astro }
        if a < -6 { return .naut }
        if a < SolarConstants.horizonDeg { return .civil }
        if a < SolarConstants.goldenMaxDeg { return .gold }
        return .day
    }
}
