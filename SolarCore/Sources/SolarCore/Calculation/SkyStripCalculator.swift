//
//  SkyStripCalculator.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

public enum SkyStripCalculator {
    public static func strip(for state: ClockState, input: ClockInput) -> SkyStrip? {
        guard let lat = input.latitudeDeg else { return nil }

        let isLatin = state.effectiveStyle != .solar
        let shiftSeconds = floorMod(state.trueSeconds - state.shownSeconds + 43_200, 86_400) - 43_200
        let shift = isLatin ? 0 : shiftSeconds / 60
        let decl = state.declRad

        var zones: [SkyZone] = []
        zones.reserveCapacity(SkyStrip.sampleCount)
        for s in 0..<SkyStrip.sampleCount {
            zones.append(SkyZones.zone(trueMin: 10 * Double(s) + 5 + shift, latDeg: lat,
                                       declRad: decl, night: input.night))
        }

        var dayMarks: [Double] = []
        var nightMarks: [Double] = []
        let h0 = state.h0
        if h0 > 0 && h0 < 180 {
            let rise = 720 - 4 * h0
            let set = 720 + 4 * h0
            let dayLength = (set - rise) / 12
            let nightLength = (1440 - (set - rise)) / 12
            for k in 0...12 {
                dayMarks.append(abscissa(rise + Double(k) * dayLength, shift: shift))
                nightMarks.append(abscissa(set + Double(k) * nightLength, shift: shift))
            }
        }

        return SkyStrip(zones: zones, dayMarks: dayMarks, nightMarks: nightMarks,
                        cursor: abscissa(state.trueSeconds / 60, shift: shift))
    }

    /// Minutes solaires vraies → abscisse sur la bande (échelle affichée).
    private static func abscissa(_ trueMin: Double, shift: Double) -> Double {
        floorMod(trueMin - shift, 1440) / 1440 * SkyStrip.width
    }
}
