//
//  ClockStateReadoutTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ClockStateReadoutTests {
    private func state(_ iso: String, legal: Bool) throws -> ClockState {
        let instant = try #require(ISO8601DateFormatter().date(from: iso))
        let zone = try #require(TimeZone(identifier: "Europe/Zurich"))
        return ClockCalculator.state(for: ClockInput(instant: instant, longitudeDeg: 6.6323, latitudeDeg: 46.5197,
                                                     timeZone: zone, usesLegalTime: legal))
    }

    @Test func legalTimeShowsSecondsOnRequest() throws {
        let summer = try state("2026-06-21T10:09:36Z", legal: true)
        #expect(summer.readoutText(withSeconds: true) == "12:09:36", "heure d’été : UTC+2")
        #expect(summer.readoutText(withSeconds: false) == "12:09")
        let winter = try state("2026-12-30T10:09:36Z", legal: true)
        #expect(winter.readoutText(withSeconds: true) == "11:09:36", "heure d’hiver : UTC+1")
    }

    @Test func secondsAreZeroPadded() throws {
        let legal = try state("2026-06-21T10:09:05Z", legal: true)
        #expect(legal.readoutText(withSeconds: true) == "12:09:05")
    }

    @Test func solarTimeNeverShowsSeconds() throws {
        let solar = try state("2026-06-21T10:09:36Z", legal: false)
        #expect(!solar.isLegalTime)
        #expect(solar.readoutText(withSeconds: true) == solar.displayText)
        #expect(solar.readoutText(withSeconds: true).filter { $0 == ":" }.count == 1)
    }

    @Test func theMinutesAlwaysMatchTheDefaultText() throws {
        let legal = try state("2026-06-21T10:09:59Z", legal: true)
        #expect(legal.readoutText(withSeconds: true).hasPrefix(legal.displayText))
    }
}
