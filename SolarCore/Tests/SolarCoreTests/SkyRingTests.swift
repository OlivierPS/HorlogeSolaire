//
//  SkyRingTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRingTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722

    private var snapshotInstant: Date {
        civilToInstant(year: 2026, month: 12, day: 13, hour: 20, minute: 0, timeZone: Self.london)
    }

    private func make(_ dial: DialKind, instant: Date, night: NightSetting = .nautical,
                      mode: RingMode = .near, fixed: Bool = false) -> (ClockState, SkyRing) {
        let input = ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: Self.lat,
                               timeZone: Self.london, night: night, dial: dial)
        let state = ClockCalculator.state(for: input)
        return (state, SkyRingCalculator.ring(for: state, input: input, mode: mode, dateIsFixed: fixed))
    }

    @Test func latinArcsMatchReferenceSnapshot() {
        let (_, ring) = make(.latinTwoHandsZeroBottom, instant: snapshotInstant, fixed: true)
        #expect(ring.zones.count == 360)
        #expect(ring.arcs == [
            RingArc(startDeg: 134, endDeg: 180, zone: .gold),
            RingArc(startDeg: 180, endDeg: 195, zone: .civil),
            RingArc(startDeg: 195, endDeg: 211, zone: .naut),
            RingArc(startDeg: 211, endDeg: 360, zone: .night)
        ])
    }

    @Test func tickZonesMatchReferenceSnapshot() {
        let (_, ring) = make(.latinTwoHandsZeroBottom, instant: snapshotInstant, fixed: true)
        #expect(ring.tickZone(index: 22, count: 60) == nil)
        #expect(ring.tickZone(index: 23, count: 60) == .gold)
        #expect(ring.tickZone(index: 24, count: 60) == .gold)
        #expect(ring.tickZone(index: 25, count: 60) == nil)
        for i in 26...29 { #expect(ring.tickZone(index: i, count: 60) == .gold) }
        #expect(ring.tickZone(index: 30, count: 60) == nil)
        #expect(ring.tickZone(index: 31, count: 60) == .civil)
        #expect(ring.tickZone(index: 32, count: 60) == .civil)
        #expect(ring.tickZone(index: 33, count: 60) == .naut)
        #expect(ring.tickZone(index: 34, count: 60) == .naut)
        #expect(ring.tickZone(index: 36, count: 60) == .night)
    }

    @Test func offAndNearModes() {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        let trueNoon = noon.addingTimeInterval(-240 * Self.lon - 60 * eot)
        let decl = SunEphemeris.position(at: trueNoon).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: Self.lat, declRad: decl)
        let sunset = trueNoon.addingTimeInterval(4 * h0 * 60)

        #expect(make(.trueSolar, instant: sunset, mode: .off).1.arcs.isEmpty)
        #expect(make(.trueSolar, instant: trueNoon, mode: .near).1.arcs.isEmpty)
        #expect(!make(.trueSolar, instant: sunset, mode: .near).1.arcs.isEmpty)
        #expect(!make(.trueSolar, instant: trueNoon, mode: .always).1.arcs.isEmpty)
    }

    @Test func solarRingAlignsWithSunset() throws {
        let (state, ring) = make(.trueSolar, instant: snapshotInstant, mode: .always)
        let sunset = try #require(state.sunsetMin)
        let expected = (sunset - 720) / 2
        let gold = try #require(ring.arcs.first { $0.zone == .gold })
        let civil = try #require(ring.arcs.first { $0.zone == .civil })
        #expect(abs(gold.endDeg - expected) <= 1.5)
        #expect(abs(civil.startDeg - expected) <= 1.5)
    }
}
