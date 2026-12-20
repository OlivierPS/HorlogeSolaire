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
    /// 2026-12-14 12:00 UTC.
    private let instant = Date(timeIntervalSince1970: 1_797_249_600)

    private func makeInput(dial: DialKind, latitude: Double? = 51.47722,
                           night: NightSetting = .civil) -> ClockInput {
        ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: latitude,
                   timeZone: TimeZone(identifier: "Europe/London")!, night: night, dial: dial)
    }

    @Test func zonesMatchReferenceAtGreenwich() throws {
        let input = makeInput(dial: .trueSolar)
        let state = ClockCalculator.state(for: input)
        let strip = try #require(SkyStripCalculator.strip(for: state, input: input))
        #expect(strip.zones.count == 144)
        let expected: [(ClosedRange<Int>, SkyZone)] = [
            (0...43, .night), (44...47, .civil), (48...53, .gold), (54...89, .day),
            (90...95, .gold), (96...99, .civil), (100...143, .night)
        ]
        for (range, zone) in expected {
            for s in range {
                #expect(strip.zones[s] == zone, "sample \(s)")
            }
        }
    }

    @Test func nauticalThresholdRevealsNauticalSamples() throws {
        let input = makeInput(dial: .trueSolar, night: .nautical)
        let state = ClockCalculator.state(for: input)
        let strip = try #require(SkyStripCalculator.strip(for: state, input: input))
        let expected: [(ClosedRange<Int>, SkyZone)] = [
            (0...39, .night), (40...43, .naut), (44...47, .civil), (48...53, .gold),
            (54...89, .day), (90...95, .gold), (96...99, .civil), (100...103, .naut),
            (104...143, .night)
        ]
        for (range, zone) in expected {
            for s in range {
                #expect(strip.zones[s] == zone, "sample \(s)")
            }
        }
    }

    @Test func latinMarksSpanSunriseToSunset() throws {
        let input = makeInput(dial: .trueSolar)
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
        for dial in [DialKind.trueSolar, .legal] {
            let input = makeInput(dial: dial)
            let state = ClockCalculator.state(for: input)
            let strip = try #require(SkyStripCalculator.strip(for: state, input: input))
            #expect(abs(strip.cursor - state.shownSeconds / 240) < 1e-6)
        }
    }

    @Test func noLatitudeGivesNoStrip() {
        let input = makeInput(dial: .trueSolar, latitude: nil)
        let state = ClockCalculator.state(for: input)
        #expect(SkyStripCalculator.strip(for: state, input: input) == nil)
    }
}
