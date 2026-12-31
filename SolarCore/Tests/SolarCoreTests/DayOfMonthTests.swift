//
//  DayOfMonthTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 19.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct DayOfMonthTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722

    private func day(_ instant: Date, _ timeType: TimeType) -> Int {
        let input = ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: Self.lat,
                               timeZone: Self.london, timeType: timeType)
        return ClockCalculator.dayOfMonth(for: ClockCalculator.state(for: input), input: input)
    }

    private func civil(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        civilToInstant(year: y, month: m, day: d, hour: h, minute: min, timeZone: Self.london)
    }

    private var trueNoon: Date {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-240 * Self.lon - 60 * eot)
    }

    private var meanNoon: Date {
        UTCDate.noon(year: 2026, month: 12, day: 14).addingTimeInterval(-240 * Self.lon)
    }

    @Test func legalDateChangesAtCivilMidnight() {
        #expect(day(civil(2026, 12, 13, 23, 59), .legal) == 13)
        #expect(day(civil(2026, 12, 14, 0, 0), .legal) == 14)
    }

    @Test func legalDateRollsOverMonthsAndYearsAndSummerTime() {
        #expect(day(civil(2026, 12, 31, 23, 59), .legal) == 31)
        #expect(day(civil(2027, 1, 1, 0, 0), .legal) == 1)
        #expect(day(civil(2026, 6, 30, 23, 59), .legal) == 30)
        #expect(day(civil(2026, 7, 1, 0, 0), .legal) == 1)
    }

    @Test func trueSolarDateChangesAtTrueMidnight() {
        let midnight = trueNoon.addingTimeInterval(-12 * 3600)
        for timeType in [TimeType.trueSolar, .latin, .latin] {
            #expect(day(midnight.addingTimeInterval(-120), timeType) == 13, "\(timeType) avant")
            #expect(day(midnight.addingTimeInterval(120), timeType) == 14, "\(timeType) après")
        }
    }

    @Test func meanSolarDateChangesAtMeanMidnight() {
        let midnight = meanNoon.addingTimeInterval(-12 * 3600)
        #expect(day(midnight.addingTimeInterval(-120), .meanSolar) == 13)
        #expect(day(midnight.addingTimeInterval(120), .meanSolar) == 14)
    }

    @Test func solarDateLagsCivilDateJustAfterCivilMidnight() {
        // Summer time (UTC+1) at longitude 0: solar time is about one hour behind civil time.
        let afterMidnight = civil(2026, 6, 14, 0, 0)
        #expect(day(afterMidnight, .legal) == 14)
        #expect(day(afterMidnight, .trueSolar) == 13)
    }
}
