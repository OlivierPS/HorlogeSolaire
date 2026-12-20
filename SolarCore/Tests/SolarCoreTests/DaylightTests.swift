//
//  DaylightTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct DaylightTests {
    static let tol = 1e-9

    private func check(_ value: Double, _ expected: Double?, _ label: String) {
        guard let expected else { return }
        #expect(abs(value - expected) <= Self.tol, "\(label)")
    }

    @Test func daylightMatchesReference() throws {
        let cases = try ReferenceFile.load().daylight
        #expect(cases.count == 35)
        for c in cases {
            let d = DaylightAngles(latDeg: c.latDeg, declRad: c.declRad)
            check(d.h0, c.expected.H0, "\(c.id) H0")
            check(d.hGold, c.expected.Hgold, "\(c.id) Hgold")
            check(d.hCivil, c.expected.Hcivil, "\(c.id) Hcivil")
            check(d.hNaut, c.expected.Hnaut, "\(c.id) Hnaut")
            check(d.hAstro, c.expected.Hastro, "\(c.id) Hastro")
            check(d.sunriseTrueMin, c.expected.sunriseTrueMin, "\(c.id) sunrise")
            check(d.sunsetTrueMin, c.expected.sunsetTrueMin, "\(c.id) sunset")
            check(d.dayLengthMin, c.expected.dayLengthMin, "\(c.id) dayLength")
        }
    }

    @Test func zonesMatchReference() throws {
        let cases = try ReferenceFile.load().zones
        #expect(cases.count == 18)
        for c in cases {
            let night = try #require(NightSetting(rawValue: c.nightSetting), "\(c.id) nightSetting")
            #expect(!c.hourly.isEmpty, "\(c.id) hourly")
            for h in c.hourly {
                let z = SkyZones.zone(trueMin: h.trueMin, latDeg: c.latDeg,
                                      declRad: c.declRad, night: night)
                #expect(z.rawValue == h.zone, "\(c.id) trueMin=\(h.trueMin)")
            }
        }
    }
}
