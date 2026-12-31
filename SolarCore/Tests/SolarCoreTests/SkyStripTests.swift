//
//  SkyStripTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyStripTests {
    private static let lat = 51.47722

    /// 2026-12-14 12:00 UTC.
    private let instant = Date(timeIntervalSince1970: 1_797_249_600)

    private func makeInput(timeType: TimeType, latitude: Double? = SkyStripTests.lat) -> ClockInput {
        ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: latitude,
                   timeZone: TimeZone(identifier: "Europe/London")!, timeType: timeType)
    }

    /// La bande est toujours complète : heure dorée et trois crépuscules, la nuit sous −18°.
    /// Les seuils sont recalculés ici à partir de l’altitude du Soleil, sans passer par `SkyZones`.
    @Test func zonesFollowTheTrueAltitudeThresholds() throws {
        let input = makeInput(timeType: .trueSolar)
        let state = ClockCalculator.state(for: input)
        let strip = try #require(SkyStripCalculator.strip(for: state, input: input))
        #expect(strip.zones.count == 144)
        var mismatches: [Int] = []
        for s in 0..<144 {
            let alt = SolarGeometry.altitudeDeg(trueMin: 10 * Double(s) + 5, latDeg: Self.lat,
                                                declRad: state.declRad)
            let expected: SkyZone
            if alt < -18 {
                expected = .night
            } else if alt < -12 {
                expected = .astro
            } else if alt < -6 {
                expected = .naut
            } else if alt < SolarConstants.horizonDeg {
                expected = .civil
            } else if alt < SolarConstants.goldenMaxDeg {
                expected = .gold
            } else {
                expected = .day
            }
            if strip.zones[s] != expected { mismatches.append(s) }
        }
        #expect(mismatches.isEmpty, "échantillons en écart : \(mismatches.prefix(8))")
    }

    @Test func zonesMatchReferenceAtGreenwich() throws {
        let input = makeInput(timeType: .trueSolar)
        let state = ClockCalculator.state(for: input)
        let strip = try #require(SkyStripCalculator.strip(for: state, input: input))
        let expected: [(ClosedRange<Int>, SkyZone)] = [
            (40...43, .naut), (44...47, .civil), (48...53, .gold), (54...89, .day),
            (90...95, .gold), (96...99, .civil), (100...103, .naut)
        ]
        for (range, zone) in expected {
            for s in range {
                #expect(strip.zones[s] == zone, "sample \(s)")
            }
        }
        #expect(strip.zones[39] == .astro)
        #expect(strip.zones[104] == .astro)
        for s in 0...39 {
            #expect([SkyZone.night, .astro].contains(strip.zones[s]), "sample \(s)")
        }
        for s in 104...143 {
            #expect([SkyZone.night, .astro].contains(strip.zones[s]), "sample \(s)")
        }
        #expect(strip.zones.contains(.night))
    }

    @Test func latinMarksSpanSunriseToSunset() throws {
        let input = makeInput(timeType: .trueSolar)
        let state = ClockCalculator.state(for: input)
        let strip = try #require(SkyStripCalculator.strip(for: state, input: input))
        #expect(strip.dayMarks.count == 13)
        #expect(strip.nightMarks.count == 13)
        #expect(abs(strip.dayMarks[0] - 120.91) < 0.3)
        #expect(abs(strip.dayMarks[12] - 239.09) < 0.3)
        #expect(abs(strip.dayMarks[6] - 180) < 1e-6)
        #expect(abs(strip.nightMarks[0] - 239.09) < 0.3)
        let midnight = strip.nightMarks[6]
        #expect(min(midnight, 360 - midnight) < 1e-6)
    }

    @Test func cursorFollowsShownTime() throws {
        for timeType in [TimeType.trueSolar, .legal] {
            let input = makeInput(timeType: timeType)
            let state = ClockCalculator.state(for: input)
            let strip = try #require(SkyStripCalculator.strip(for: state, input: input))
            #expect(abs(strip.cursor - state.shownSeconds / 240) < 1e-6)
        }
    }

    @Test func noLatitudeGivesNoStrip() {
        let input = makeInput(timeType: .trueSolar, latitude: nil)
        let state = ClockCalculator.state(for: input)
        #expect(SkyStripCalculator.strip(for: state, input: input) == nil)
    }
}
