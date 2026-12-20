//
//  Internals.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

func floorMod(_ a: Double, _ n: Double) -> Double {
    (fmod(a, n) + n).truncatingRemainder(dividingBy: n)
}

enum UTCDate {
    static func noon(year: Int, month: Int, day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let parts = DateComponents(year: year, month: month, day: day, hour: 12)
        guard let date = calendar.date(from: parts) else {
            preconditionFailure("Invalid UTC date \(year)-\(month)-\(day)")
        }
        return date
    }
}
