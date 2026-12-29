//
//  DateLineTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct DateLineTests {
    private let french = Locale(identifier: "fr_FR")
    private let english = Locale(identifier: "en_US")

    /// Mardi 29 décembre 2026, à minuit UTC.
    private var tuesday: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: 29))!
    }

    @Test func rawValuesAreStoredAndNeverChange() {
        #expect(DateLineFormat.off.rawValue == 0)
        #expect(DateLineFormat.weekdayDayMonthYear.rawValue == 1)
        #expect(DateLineFormat.dayMonthYear.rawValue == 2)
        #expect(DateLineFormat.weekdayDayMonth.rawValue == 3)
        #expect(DateLineFormat.dayMonth.rawValue == 4)
        #expect(DateLineFormat.formats.count == 4)
    }

    @Test func offGivesNothing() {
        #expect(DateLine.text(format: .off, date: tuesday, locale: french) == nil)
    }

    @Test func frenchFormats() {
        #expect(DateLine.text(format: .weekdayDayMonthYear, date: tuesday, locale: french) == "Mardi 29 décembre 2026")
        #expect(DateLine.text(format: .dayMonthYear, date: tuesday, locale: french) == "29 décembre 2026")
        #expect(DateLine.text(format: .weekdayDayMonth, date: tuesday, locale: french) == "Mardi 29 décembre")
        #expect(DateLine.text(format: .dayMonth, date: tuesday, locale: french) == "29 décembre")
    }

    @Test func englishFormatsContainTheRightElements() throws {
        let full = try #require(DateLine.text(format: .weekdayDayMonthYear, date: tuesday, locale: english))
        for part in ["Tuesday", "December", "29", "2026"] { #expect(full.contains(part), "\(full)") }
        let short = try #require(DateLine.text(format: .dayMonth, date: tuesday, locale: english))
        #expect(short.contains("December") && short.contains("29"))
        #expect(!short.contains("2026") && !short.contains("Tuesday"), "\(short)")
    }

    @Test func theDayIsReadInTheGivenTimeZone() {
        let lateEvening = tuesday.addingTimeInterval(23 * 3600)
        let utc = DateLine.text(format: .dayMonth, date: lateEvening, timeZone: .gmt, locale: french)
        let tokyo = DateLine.text(format: .dayMonth, date: lateEvening,
                                  timeZone: TimeZone(identifier: "Asia/Tokyo")!, locale: french)
        #expect(utc == "29 décembre")
        #expect(tokyo == "30 décembre")
    }
}
