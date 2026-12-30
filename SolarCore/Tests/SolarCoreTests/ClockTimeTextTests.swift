//
//  ClockTimeTextTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ClockTimeTextTests {
    private let french = Locale(identifier: "fr_FR")
    private let english = Locale(identifier: "en_US")
    private let zurich = TimeZone(identifier: "Europe/Zurich")!
    private let tokyo = TimeZone(identifier: "Asia/Tokyo")!

    /// Mercredi 30 décembre 2026, 18:58:12 UTC (19:58:12 à Zurich, 03:58:12 le lendemain à Tokyo).
    private var instant: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: 30,
                                                   hour: 18, minute: 58, second: 12))!
    }

    @Test func frenchWithSeconds() {
        #expect(ClockTimeText.text(instant, timeZone: zurich, withSeconds: true, locale: french) == "19:58:12")
    }

    @Test func frenchWithoutSeconds() {
        #expect(ClockTimeText.text(instant, timeZone: zurich, withSeconds: false, locale: french) == "19:58")
    }

    @Test func theTimeIsReadInTheGivenTimeZone() {
        #expect(ClockTimeText.text(instant, timeZone: tokyo, withSeconds: true, locale: french) == "03:58:12")
        #expect(ClockTimeText.text(instant, timeZone: .gmt, withSeconds: true, locale: french) == "18:58:12")
    }

    @Test func englishUsesTheTwelveHourClock() {
        let withSeconds = ClockTimeText.text(instant, timeZone: zurich, withSeconds: true, locale: english)
        #expect(withSeconds.contains("7:58:12") && withSeconds.contains("PM"), "\(withSeconds)")
        let short = ClockTimeText.text(instant, timeZone: zurich, withSeconds: false, locale: english)
        #expect(short.contains("7:58") && short.contains("PM") && !short.contains(":12"), "\(short)")
    }
}
