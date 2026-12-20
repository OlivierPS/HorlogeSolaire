//
//  EquationOfTimePoints.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public enum EotPointKind: String, Sendable {
    case zero
    case inflection
    case globalMax = "global max"
    case globalMin = "global min"
    case localMax = "local max"
    case localMin = "local min"
}

public struct EotPoint: Sendable, Equatable {
    public let dayIndex: Int
    public let kind: EotPointKind
    public let date: String
    public let eotMinutes: Double
}

public enum EquationOfTimePoints {
    public static func points(year: Int) -> [EotPoint] {
        let jan1 = UTCDate.noon(year: year, month: 1, day: 1).timeIntervalSince1970
        let isLeap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
        let n = isLeap ? 366 : 365

        func date(_ j: Int) -> Date { Date(timeIntervalSince1970: jan1 + Double(j) * 86_400) }
        let values = (-1...(n + 1)).map { SunEphemeris.position(at: date($0)).eotMinutes }
        func v(_ j: Int) -> Double { values[j + 1] }

        var out: [(j: Int, kind: EotPointKind)] = []
        var ext: [(j: Int, isMax: Bool, val: Double)] = []

        for j in 0..<n {
            let a = v(j - 1), b = v(j), c = v(j + 1)
            let d2 = c - 2 * b + a
            let d2n = v(j + 2) - 2 * c + b
            if b * c < 0 { out.append((abs(b) < abs(c) ? j : j + 1, .zero)) }
            if b >= a && b > c { ext.append((j, true, b)) }
            if b <= a && b < c { ext.append((j, false, b)) }
            if d2 * d2n < 0 { out.append((abs(d2) < abs(d2n) ? j : j + 1, .inflection)) }
        }

        let gmax = ext.map(\.val).max() ?? .nan
        let gmin = ext.map(\.val).min() ?? .nan
        for e in ext {
            let kind: EotPointKind =
                e.val == gmax ? .globalMax
                : e.val == gmin ? .globalMin
                : e.isMax ? .localMax : .localMin
            out.append((e.j, kind))
        }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]

        return out.enumerated()
            .sorted { ($0.element.j, $0.offset) < ($1.element.j, $1.offset) }
            .map { item in
                let j = item.element.j
                return EotPoint(dayIndex: j, kind: item.element.kind,
                                date: formatter.string(from: date(j)), eotMinutes: v(j))
            }
    }
}
