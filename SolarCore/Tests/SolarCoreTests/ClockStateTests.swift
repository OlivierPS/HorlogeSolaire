//
//  ClockStateTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct ClockStateTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722

    private func input(style: DialStyle, mode: SolarMode = .trueTime,
                       lat: Double? = ClockStateTests.lat,
                       y: Int = 2026, m: Int = 12, d: Int = 13) -> ClockInput {
        let instant = civilToInstant(year: y, month: m, day: d, hour: 20, minute: 0, timeZone: Self.london)
        return ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: lat,
                          timeZone: Self.london, style: style, solarMode: mode)
    }

    @Test func matchesPrototypeSnapshot() throws {
        let s = ClockCalculator.state(for: input(style: .latinTwoHands))
        #expect(s.effectiveStyle == .latinTwoHands)
        #expect(hms(Double(s.utcSeconds) + s.utcOffsetMin * 60) == "20:00:00")
        #expect(s.utcOffsetMin == 0)
        #expect(hms(s.meanSeconds) == "20:00:00")
        #expect(signed(s.eotMinutes * 60) == "+5 min 41 s")
        #expect(hms(s.trueSeconds) == "20:05:40")
        #expect(signed(s.meanMinusCivilSec) == "+0 min 00 s")
        #expect(signed(s.trueMinusCivilSec) == "+5 min 41 s")
        #expect(String(format: "%.1f", try #require(s.altitudeDeg)) == "-37.3")
        #expect(hm(try #require(s.sunriseMin)) == "08:03")
        #expect(hm(try #require(s.sunsetMin)) == "15:56")
        guard case let .regular(minutes)? = s.dayLength else {
            Issue.record("dayLength should be regular")
            return
        }
        #expect(duration(minutes) == "7 h 53 min")
        let lh = try #require(s.latinHour)
        #expect(lh.name == "quarta")
        #expect(lh.period == .noctis)
        #expect(Int(lh.lengthMin.rounded()) == 81)
        #expect(s.displayText == "03.09 noctis")
    }

    @Test func meanModeAndQuantization() {
        let s = ClockCalculator.state(for: input(style: .solar, mode: .meanTime))
        #expect(s.effectiveStyle == .solar)
        #expect(s.shownSeconds == s.meanSeconds)
        #expect(s.quantizedSeconds == floor(s.shownSeconds))
        #expect(s.quantizedSeconds <= s.shownSeconds && s.shownSeconds - s.quantizedSeconds < 1)
        #expect(s.displayText == "20:00")
    }

    @Test func fallsBackToSolarWithoutSunEvents() {
        let polar = ClockCalculator.state(for: input(style: .latinTwoHands, lat: 89, m: 6, d: 21))
        #expect(polar.effectiveStyle == .solar)
        #expect(polar.tau == nil)
        #expect(polar.dayLength == .polarDay)
        #expect(polar.sunriseMin == nil)
        #expect(polar.latinHour == nil)
    }

    @Test func withoutLatitude() {
        let s = ClockCalculator.state(for: input(style: .latinIndex, lat: nil))
        #expect(s.effectiveStyle == .solar)
        #expect(s.altitudeDeg == nil)
        #expect(s.dayLength == nil)
        #expect(s.currentZone == nil)
    }
}
