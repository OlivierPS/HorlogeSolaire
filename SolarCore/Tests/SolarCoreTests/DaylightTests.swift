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

    /// Ancienne limite de la nuit d’un cas de référence : tout ce qui est plus sombre est « night ».
    private func darkestTwilight(for nightSetting: String) -> SkyZone? {
        switch nightSetting {
        case "civil": .civil
        case "nautical": .naut
        case "astro": .astro
        default: nil
        }
    }

    private func collapsed(_ zone: SkyZone, darkest: SkyZone) -> SkyZone {
        let order: [SkyZone] = [.night, .astro, .naut, .civil, .gold, .day]
        guard let zoneIndex = order.firstIndex(of: zone),
              let darkestIndex = order.firstIndex(of: darkest) else { return zone }
        return zoneIndex < darkestIndex ? .night : zone
    }

    @Test func zonesMatchReference() throws {
        let cases = try ReferenceFile.load().zones
        #expect(cases.count == 18)
        for c in cases {
            let darkest = try #require(darkestTwilight(for: c.nightSetting), "\(c.id) nightSetting")
            #expect(!c.hourly.isEmpty, "\(c.id) hourly")
            for h in c.hourly {
                let zone = SkyZones.zone(trueMin: h.trueMin, latDeg: c.latDeg, declRad: c.declRad)
                #expect(collapsed(zone, darkest: darkest).rawValue == h.zone, "\(c.id) trueMin=\(h.trueMin)")
            }
        }
    }
}
