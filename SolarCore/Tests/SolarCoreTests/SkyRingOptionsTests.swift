//
//  SkyRingOptionsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRingOptionsTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722

    private func ring(_ options: RingOptions?) -> SkyRing {
        let instant = civilToInstant(year: 2026, month: 12, day: 13, hour: 20, minute: 0, timeZone: Self.london)
        let input = ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: Self.lat,
                               timeZone: Self.london, night: .nautical, dial: .latinTwoHandsZeroBottom)
        let state = ClockCalculator.state(for: input)
        if let options {
            return SkyRingCalculator.ring(for: state, input: input, mode: .always,
                                          dateIsFixed: true, options: options)
        }
        return SkyRingCalculator.ring(for: state, input: input, mode: .always, dateIsFixed: true)
    }

    private let gold = RingArc(startDeg: 134, endDeg: 180, zone: .gold)
    private let civil = RingArc(startDeg: 180, endDeg: 195, zone: .civil)
    private let naut = RingArc(startDeg: 195, endDeg: 211, zone: .naut)
    private let night = RingArc(startDeg: 211, endDeg: 360, zone: .night)

    @Test func defaultOptionsKeepReferenceBehavior() {
        #expect(ring(nil).arcs == [gold, civil, naut, night])
        #expect(ring(RingOptions()).arcs == [gold, civil, naut, night])
    }

    @Test func hidingNightKeepsTwilightsAndGoldenHour() {
        let r = ring(RingOptions(showGoldenHour: true, showNight: false))
        #expect(r.arcs == [gold, civil, naut])
        #expect(r.tickZone(index: 36, count: 60) == nil)
        #expect(r.tickZone(index: 24, count: 60) == .gold)
    }

    @Test func hidingGoldenHourKeepsTwilightsAndNight() {
        let r = ring(RingOptions(showGoldenHour: false, showNight: true))
        #expect(r.arcs == [civil, naut, night])
        #expect(r.tickZone(index: 24, count: 60) == nil)
    }

    @Test func hidingBothLeavesOnlyTwilights() {
        let r = ring(RingOptions(showGoldenHour: false, showNight: false))
        #expect(r.arcs == [civil, naut])
    }
}
