//
//  SextantClockDigitsTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 02.01.2027.
//

import Testing
@testable import HorlogeSolaire

struct SextantClockDigitsTests {

    @Test func theTimeIsSplitInThreeGroupsOfTwoDigits() {
        // 01:02:03 = 3 723 s.
        let texts = SextantDesign.clockTexts(time: 3_723, use24Hour: true)
        #expect(texts.hours == " 1" && texts.minutes == "02" && texts.seconds == "03")
        let late = SextantDesign.clockTexts(time: 23 * 3600 + 59 * 60 + 59, use24Hour: true)
        #expect(late.hours == "23" && late.minutes == "59" && late.seconds == "59")
    }

    @Test func midnightIsZeroOn24HoursAndTwelveOn12Hours() {
        #expect(SextantDesign.clockTexts(time: 0, use24Hour: true).hours == " 0")
        #expect(SextantDesign.clockTexts(time: 0, use24Hour: false).hours == "12")
        #expect(SextantDesign.clockTexts(time: 12 * 3600, use24Hour: false).hours == "12")
    }

    @Test func theAfternoonHoursFoldOn12Hours() {
        #expect(SextantDesign.clockTexts(time: 13 * 3600 + 5 * 60 + 9, use24Hour: false).hours == " 1")
        #expect(SextantDesign.clockTexts(time: 22 * 3600, use24Hour: false).hours == "10")
    }

    @Test func theDefaultsAreTheColonOn24Hours() {
        #expect(SextantMetrics.standard.timeSeparator == .colon)
        #expect(SextantMetrics.standard.timeIs24Hour)
    }
}
