//
//  LatinHours.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public enum LatinHours {
    static let names = ["prima", "secunda", "tertia", "quarta", "quinta", "sexta",
                        "septima", "octava", "nona", "decima", "undecima", "duodecima"]

    public static func hour(trueMin: Double, h0: Double) -> LatinHour? {
        if h0 <= 0 || h0 >= 180 { return nil }
        let rise = 720 - 4 * h0, set = 720 + 4 * h0
        let dayLen = set - rise, nightLen = 1440 - dayLen
        let t = floorMod(trueMin, 1440)
        if t >= rise && t < set {
            let length = dayLen / 12
            let k = min(11, Int(floor((t - rise) / length)))
            return LatinHour(index: k, name: names[k], period: .diei, lengthMin: length)
        }
        let length = nightLen / 12
        let k = min(11, Int(floor(floorMod(t - set, 1440) / length)))
        return LatinHour(index: k, name: names[k], period: .noctis, lengthMin: length)
    }

    public static func tau(trueMin: Double, h0: Double) -> Double? {
        if h0 <= 0 || h0 >= 180 { return nil }
        let rise = 720 - 4 * h0, set = 720 + 4 * h0
        let dayLen = set - rise
        let t = floorMod(trueMin, 1440)
        if t >= rise && t < set { return 12 * (t - rise) / dayLen }
        return floorMod(12 + 12 * floorMod(t - set, 1440) / (1440 - dayLen), 24)
    }

    public static func trueMin(tau: Double, h0: Double) -> Double {
        let rise = 720 - 4 * h0, set = 720 + 4 * h0
        let dayLen = set - rise
        let x = floorMod(tau, 24)
        if x < 12 { return rise + x / 12 * dayLen }
        return floorMod(set + (x - 12) / 12 * (1440 - dayLen), 1440)
    }
}
