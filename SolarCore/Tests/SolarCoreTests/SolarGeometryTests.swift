//
//  SolarGeometryTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct SolarGeometryTests {
    static let tol = 1e-9

    @Test func altitudeMatchesReference() throws {
        let cases = try ReferenceFile.load().altitude
        #expect(cases.count == 84)
        for c in cases {
            let v = SolarGeometry.altitudeDeg(trueMin: c.trueMin, latDeg: c.latDeg, declRad: c.declRad)
            #expect(abs(v - c.expected.altitudeDeg) <= Self.tol, "\(c.id)")
        }
    }

    @Test func hourAngleMatchesReference() throws {
        let cases = try ReferenceFile.load().hourAngle
        #expect(cases.count == 105)
        for c in cases {
            let v = SolarGeometry.hourAngleDeg(altDeg: c.altDeg, latDeg: c.latDeg, declRad: c.declRad)
            #expect(abs(v - c.expected.hourAngleDeg) <= Self.tol, "\(c.id)")
        }
    }
}
