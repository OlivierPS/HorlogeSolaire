//
//  SunEphemerisTests.swift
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

@Suite struct SunEphemerisTests {
    static let tol = 1e-9

    @Test func matchesReferenceSun() throws {
        let cases = try ReferenceFile.load().sun
        #expect(cases.count == 13)
        for c in cases {
            let p = SunEphemeris.position(at: try instant(c.instantUTC))
            #expect(abs(p.lambdaDeg - c.expected.lambdaDeg) <= Self.tol, "\(c.id) lambdaDeg")
            #expect(abs(p.declRad - c.expected.declRad) <= Self.tol, "\(c.id) declRad")
            #expect(abs(p.declDeg - c.expected.declDeg) <= Self.tol, "\(c.id) declDeg")
            #expect(abs(p.eotMinutes - c.expected.eotMinutes) <= Self.tol, "\(c.id) eotMinutes")
        }
    }

    @Test func matchesMeeusExample25a() throws {
        let m = try ReferenceFile.load().meeus_example_25a
        let p = SunEphemeris.position(at: try instant(m.instantUTC))
        #expect(abs(p.lambdaDeg - m.published.lambdaDeg) <= m.tolerance_abs_deg)
        #expect(abs(p.declDeg - m.published.declinationDeg) <= m.tolerance_abs_deg)
    }
}
