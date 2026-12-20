//
//  SeasonsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

private func instant(_ iso: String) throws -> Date {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    guard let d = f.date(from: iso) else { throw ReferenceFile.LoadError.resourceMissing }
    return d
}

private extension Season {
    var referenceName: String {
        switch self {
        case .marchEquinox: "March equinox"
        case .juneSolstice: "June solstice"
        case .septemberEquinox: "September equinox"
        case .decemberSolstice: "December solstice"
        }
    }
}

@Suite struct SeasonsTests {
    @Test func seasonInstantsMatchReference() throws {
        let cases = try ReferenceFile.load().seasons
        #expect(cases.count == 4)
        for c in cases {
            #expect(Season.allCases.map(\.referenceName) == c.names, "\(c.year) names")
            for (k, season) in Season.allCases.enumerated() {
                let got = season.instant(year: c.year)
                let want = try instant(c.instantsUTC[k])
                let diffMs = abs(got.timeIntervalSince1970 - want.timeIntervalSince1970) * 1000
                #expect(diffMs <= 1, "\(c.year) \(season.referenceName) diff \(diffMs) ms")
            }
        }
    }

    @Test func eotPointsMatchReference() throws {
        let cases = try ReferenceFile.load().eotPoints
        #expect(cases.count == 3)
        for c in cases {
            let pts = EquationOfTimePoints.points(year: c.year)
            #expect(pts.count == c.points.count, "\(c.year) count")
            for (p, ref) in zip(pts, c.points) {
                #expect(p.date == ref.date, "\(c.year) date \(ref.date)")
                #expect(p.kind.rawValue == ref.type, "\(c.year) \(ref.date) type")
                #expect(abs(p.eotMinutes - ref.eotMinutes) <= 1e-9, "\(c.year) \(ref.date) eot")
            }
        }
    }
}
