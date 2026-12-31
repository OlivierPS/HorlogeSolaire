//
//  DaytimeTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct DaytimeTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722

    private func keyInstants() -> (noon: Date, sunrise: Date, sunset: Date) {
        let noonUTC = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noonUTC).eotMinutes
        let trueNoon = noonUTC.addingTimeInterval(-240 * Self.lon - 60 * eot)
        let decl = SunEphemeris.position(at: trueNoon).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: Self.lat, declRad: decl)
        return (trueNoon, trueNoon.addingTimeInterval(-4 * h0 * 60), trueNoon.addingTimeInterval(4 * h0 * 60))
    }

    private func state(_ timeType: TimeType, _ instant: Date, lat: Double? = DaytimeTests.lat) -> ClockState {
        ClockCalculator.state(for: ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: lat,
                                              timeZone: Self.london, timeType: timeType))
    }

    @Test func allDialsAtNoonAndMidnight() {
        let k = keyInstants()
        for timeType in TimeType.allCases {
            #expect(state(timeType, k.noon).isDaytime == true, "noon \(timeType)")
            #expect(state(timeType, k.noon.addingTimeInterval(12 * 3600)).isDaytime == false, "midnight \(timeType)")
        }
    }

    @Test func boundariesFollowTheSunNotTheDisplayedTime() {
        let k = keyInstants()
        for timeType in [TimeType.trueSolar, .meanSolar, .latin, .latin] {
            #expect(state(timeType, k.sunrise.addingTimeInterval(-120)).isDaytime == false, "before sunrise \(timeType)")
            #expect(state(timeType, k.sunrise.addingTimeInterval(120)).isDaytime == true, "after sunrise \(timeType)")
            #expect(state(timeType, k.sunset.addingTimeInterval(-120)).isDaytime == true, "before sunset \(timeType)")
            #expect(state(timeType, k.sunset.addingTimeInterval(120)).isDaytime == false, "after sunset \(timeType)")
        }
    }

    @Test func latinDialsAgreeWithTauBelowTwelve() {
        let k = keyInstants()
        for step in 0..<40 {
            let s = state(.latin, k.noon.addingTimeInterval(Double(step) * 2147))
            guard let tau = s.tau else { continue }
            if abs(tau - 12) < 0.02 || tau < 0.02 || tau > 23.98 { continue }
            #expect(s.isDaytime == (tau < 12), "step \(step), tau \(tau)")
        }
    }

    @Test func polarCasesAndMissingLatitude() {
        let summer = civilToInstant(year: 2026, month: 6, day: 21, hour: 0, minute: 30, timeZone: Self.london)
        let winter = civilToInstant(year: 2026, month: 12, day: 21, hour: 12, minute: 0, timeZone: Self.london)
        #expect(state(.trueSolar, summer, lat: 89).isDaytime == true)
        #expect(state(.trueSolar, winter, lat: 89).isDaytime == false)
        #expect(state(.trueSolar, winter, lat: nil).isDaytime == nil)
    }
}
