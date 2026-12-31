//
//  LegalTimeTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct LegalTimeTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722

    private func input(_ timeType: TimeType, y: Int, m: Int, d: Int, hour: Int, minute: Int = 0) -> ClockInput {
        let instant = civilToInstant(year: y, month: m, day: d, hour: hour, minute: minute, timeZone: Self.london)
        return ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: Self.lat,
                          timeZone: Self.london, timeType: timeType)
    }

    @Test func showsCivilTimeInWinter() {
        let s = ClockCalculator.state(for: input(.legal, y: 2026, m: 12, d: 13, hour: 20))
        #expect(s.isLegalTime)
        #expect(s.effectiveStyle == .solar)
        #expect(s.displayText == "20:00")
        #expect(s.shownSeconds == 72_000)
        #expect(abs(s.hands.hourDeg! - 240) <= 1e-9)
        #expect(abs(s.hands.minuteDeg) <= 1e-9)
    }

    @Test func showsCivilTimeInSummerWithDaylightSaving() {
        let s = ClockCalculator.state(for: input(.legal, y: 2026, m: 6, d: 21, hour: 12))
        #expect(s.utcOffsetMin == 60)
        #expect(s.displayText == "12:00")
        #expect(s.shownSeconds == 43_200)
        #expect(abs(s.hands.hourDeg! - 0) <= 1e-9)
    }

    @Test func otherSolarDialsAreNotLegal() {
        let trueState = ClockCalculator.state(for: input(.trueSolar, y: 2026, m: 12, d: 13, hour: 20))
        let meanState = ClockCalculator.state(for: input(.meanSolar, y: 2026, m: 12, d: 13, hour: 20))
        #expect(trueState.isLegalTime == false)
        #expect(meanState.isLegalTime == false)
        #expect(trueState.displayText == "20:05")
        #expect(meanState.displayText == "20:00")
    }

    @Test func sunEventsFollowTheLegalClock() throws {
        let t = ClockCalculator.state(for: input(.trueSolar, y: 2026, m: 12, d: 13, hour: 20))
        let l = ClockCalculator.state(for: input(.legal, y: 2026, m: 12, d: 13, hour: 20))
        let shiftMin = t.trueMinusCivilSec / 60
        #expect(abs(try #require(l.sunriseMin) - (try #require(t.sunriseMin) - shiftMin)) <= 1e-9)
        #expect(abs(try #require(l.sunsetMin) - (try #require(t.sunsetMin) - shiftMin)) <= 1e-9)
    }

    @Test func daytimeStaysBasedOnTheTrueSun() {
        for hour in [3, 12, 20] {
            let t = ClockCalculator.state(for: input(.trueSolar, y: 2026, m: 12, d: 13, hour: hour))
            let l = ClockCalculator.state(for: input(.legal, y: 2026, m: 12, d: 13, hour: hour))
            #expect(l.isDaytime == t.isDaytime)
        }
        #expect(ClockCalculator.state(for: input(.legal, y: 2026, m: 12, d: 13, hour: 12)).isDaytime == true)
        #expect(ClockCalculator.state(for: input(.legal, y: 2026, m: 12, d: 13, hour: 20)).isDaytime == false)
    }

    @Test func ringIsPlacedOnLegalHours() {
        let inp = input(.legal, y: 2026, m: 12, d: 13, hour: 20)
        let s = ClockCalculator.state(for: inp)
        let config = SkyRingConfig(visibility: .always, showsGoldenHour: true, upTo: .civil)
        let ring = SkyRingCalculator.ring(for: s, input: inp, config: config, isExploring: false)
        // Tick 21 = 16:12 légale = environ 16:18 vraie, soit 22 min après le coucher : crépuscule civil.
        #expect(ring.tickZone(index: 21, count: 60) == .civil)
    }
}
