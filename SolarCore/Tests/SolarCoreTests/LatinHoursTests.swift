//
//  LatinHoursTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct LatinHoursTests {
    static let tol = 1e-9

    @Test func tauMatchesReference() throws {
        let cases = try LatinReferenceFile.load().latinTau
        #expect(cases.count == 198)
        for c in cases {
            let got = LatinHours.tau(trueMin: c.trueMin, h0: c.H0)
            switch (got, c.expected) {
            case (nil, nil): break
            case let (g?, e?): #expect(abs(g - e) <= Self.tol, "H0=\(c.H0) t=\(c.trueMin)")
            default: Issue.record("nil mismatch H0=\(c.H0) t=\(c.trueMin) got=\(String(describing: got))")
            }
        }
    }

    @Test func hourMatchesReference() throws {
        let cases = try LatinReferenceFile.load().latinHour
        #expect(cases.count == 198)
        for c in cases {
            let got = LatinHours.hour(trueMin: c.trueMin, h0: c.H0)
            switch (got, c.expected) {
            case (nil, nil): break
            case let (g?, e?):
                #expect(g.name == e.name, "H0=\(c.H0) t=\(c.trueMin) name")
                #expect(g.period.rawValue == e.period, "H0=\(c.H0) t=\(c.trueMin) period")
                #expect(abs(g.lengthMin - e.length) <= Self.tol, "H0=\(c.H0) t=\(c.trueMin) length")
            default: Issue.record("nil mismatch H0=\(c.H0) t=\(c.trueMin)")
            }
        }
    }

    @Test func toTrueMatchesReference() throws {
        let cases = try LatinReferenceFile.load().latinToTrue
        #expect(cases.count == 104)
        for c in cases {
            let got = LatinHours.trueMin(tau: c.tau, h0: c.H0)
            #expect(abs(got - c.expected) <= Self.tol, "H0=\(c.H0) tau=\(c.tau)")
        }
    }

    @Test func landmarksAndRoundTrip() throws {
        let h0 = 60.0
        let rise = 720 - 4 * h0, set = 720 + 4 * h0
        #expect(abs(try #require(LatinHours.tau(trueMin: rise, h0: h0)) - 0) <= Self.tol)
        #expect(abs(try #require(LatinHours.tau(trueMin: 720, h0: h0)) - 6) <= Self.tol)
        #expect(abs(try #require(LatinHours.tau(trueMin: set, h0: h0)) - 12) <= Self.tol)
        #expect(abs(try #require(LatinHours.tau(trueMin: 0, h0: h0)) - 18) <= Self.tol)
        for t in stride(from: 0.0, to: 1440.0, by: 37.3) {
            let tau = try #require(LatinHours.tau(trueMin: t, h0: h0))
            #expect(abs(LatinHours.trueMin(tau: tau, h0: h0) - t) <= 1e-9, "round trip t=\(t)")
        }
    }
}
