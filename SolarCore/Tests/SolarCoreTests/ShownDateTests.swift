//
//  ShownDateTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ShownDateTests {
    private let london = TimeZone(identifier: "Europe/London")!

    private func shown(_ instant: Date, _ timeType: TimeType) -> [Int] {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: 51.47722,
                               timeZone: london, timeType: timeType)
        let date = ClockCalculator.shownDate(for: ClockCalculator.state(for: input), input: input)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return [parts.year ?? 0, parts.month ?? 0, parts.day ?? 0]
    }

    private func civil(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        civilToInstant(year: y, month: m, day: d, hour: h, minute: min, timeZone: london)
    }

    @Test func legalDateRollsOverTheYearAtCivilMidnight() {
        #expect(shown(civil(2026, 12, 31, 23, 59), .legal) == [2026, 12, 31])
        #expect(shown(civil(2027, 1, 1, 0, 0), .legal) == [2027, 1, 1])
    }

    @Test func solarDateLagsCivilDateJustAfterCivilMidnightInSummer() {
        let afterMidnight = civil(2026, 6, 14, 0, 0)
        #expect(shown(afterMidnight, .legal) == [2026, 6, 14])
        #expect(shown(afterMidnight, .trueSolar) == [2026, 6, 13])
    }

    @Test func dayAgreesWithDayOfMonth() {
        let instant = civil(2026, 12, 14, 12, 0)
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: 51.47722,
                               timeZone: london, timeType: .legal)
        let state = ClockCalculator.state(for: input)
        #expect(shown(instant, .legal)[2] == ClockCalculator.dayOfMonth(for: state, input: input))
    }
}
