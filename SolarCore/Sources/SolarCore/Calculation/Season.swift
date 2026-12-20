//
//  Season.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public enum Season: Int, CaseIterable, Sendable {
    case marchEquinox, juneSolstice, septemberEquinox, decemberSolstice

    public func instant(year: Int) -> Date {
        let starts = [(3, 20), (6, 21), (9, 22), (12, 21)]
        let (month, day) = starts[rawValue]
        var t = UTCDate.noon(year: year, month: month, day: day).timeIntervalSince1970 * 1000
        for _ in 0..<6 {
            let current = Date(timeIntervalSince1970: t.rounded(.towardZero) / 1000)
            let lambda = SunEphemeris.position(at: current).lambdaDeg
            let delta = floorMod(Double(rawValue * 90) - lambda + 180, 360) - 180
            t += delta / 0.9856474 * 86_400_000
        }
        return Date(timeIntervalSince1970: t.rounded(.towardZero) / 1000)
    }
}
