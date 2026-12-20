//
//  DaylightAngles.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


public struct DaylightAngles: Sendable, Equatable {
    public let h0: Double
    public let hGold: Double
    public let hCivil: Double
    public let hNaut: Double
    public let hAstro: Double

    public init(latDeg: Double, declRad: Double) {
        func angle(_ alt: Double) -> Double {
            SolarGeometry.hourAngleDeg(altDeg: alt, latDeg: latDeg, declRad: declRad)
        }
        h0 = angle(SolarConstants.horizonDeg)
        hGold = angle(SolarConstants.goldenMaxDeg)
        hCivil = angle(-6)
        hNaut = angle(-12)
        hAstro = angle(-18)
    }

    public var sunriseTrueMin: Double { 720 - 4 * h0 }
    public var sunsetTrueMin: Double { 720 + 4 * h0 }
    public var dayLengthMin: Double { sunsetTrueMin - sunriseTrueMin }
}
