//
//  WeekdayTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 23.12.2026.
//


//
//  WeekdayTests.swift
//  SolarCore
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct WeekdayTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lat = 51.47722

    private func weekday(_ instant: Date, _ dial: TimeType) -> Int {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: Self.lat,
                               timeZone: Self.london, timeType: dial)
        return ClockCalculator.weekday(for: ClockCalculator.state(for: input), input: input)
    }

    private func civil(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        civilToInstant(year: y, month: m, day: d, hour: h, minute: min, timeZone: Self.london)
    }

    @Test func knownDays() {
        #expect(weekday(civil(2026, 12, 13, 12, 0), .legal) == 1, "dimanche")
        #expect(weekday(civil(2026, 12, 14, 12, 0), .legal) == 2, "lundi")
        #expect(weekday(civil(2026, 12, 22, 12, 0), .legal) == 3, "mardi")
    }

    @Test func followsTheDisplayedTimeScale() {
        // Heure d’été (UTC+1), longitude 0 : juste après minuit civil, l’heure vraie retarde d’environ une heure.
        let afterMidnight = civil(2026, 6, 14, 0, 0)
        #expect(weekday(afterMidnight, .legal) == 1, "dimanche 14 juin")
        #expect(weekday(afterMidnight, .trueSolar) == 7, "samedi 13 juin")
        #expect(weekday(afterMidnight, .latin) == 7)
    }
}
