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

    private func make(_ dial: DialKind, instant: Date, config: SkyRingConfig,
                      exploring: Bool = false) -> (ClockState, SkyRing) {
        let input = ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: Self.lat,
                               timeZone: Self.london, dial: dial)
        let state = ClockCalculator.state(for: input)
        return (state, SkyRingCalculator.ring(for: state, input: input, config: config, isExploring: exploring))
    }

    private static func always(golden: Bool = true, upTo: TwilightLimit) -> SkyRingConfig {
        SkyRingConfig(visibility: .always, showsGoldenHour: golden, upTo: upTo)
    }

    private let gold = RingArc(startDeg: 134, endDeg: 180, zone: .gold)
    private let civil = RingArc(startDeg: 180, endDeg: 195, zone: .civil)
    private let naut = RingArc(startDeg: 195, endDeg: 211, zone: .naut)

    @Test func latinArcsMatchReferenceSnapshot() {
        let (_, ring) = make(.latin, instant: snapshotInstant, config: Self.always(upTo: .nautical))
        #expect(ring.zones.count == 360)
        #expect(ring.arcs == [gold, civil, naut])
    }

    @Test func tickZonesMatchReferenceSnapshot() {
        let (_, ring) = make(.latin, instant: snapshotInstant, config: Self.always(upTo: .nautical))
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
        #expect(ring.tickZone(index: 36, count: 60) == nil, "la nuit n’est jamais dessinée")
    }

    @Test func upToChoosesTheDarkestTwilight() {
        func arcs(_ upTo: TwilightLimit, golden: Bool = true) -> [RingArc] {
            make(.latin, instant: snapshotInstant, config: Self.always(golden: golden, upTo: upTo)).1.arcs
        }
        #expect(arcs(.noTwilight) == [gold])
        #expect(arcs(.civil) == [gold, civil])
        #expect(arcs(.nautical) == [gold, civil, naut])
        let astro = arcs(.astronomical)
        #expect(Array(astro.prefix(3)) == [gold, civil, naut])
        #expect(astro.count == 4)
        #expect(astro.last?.zone == .astro)
        #expect(astro.last?.startDeg == 211)
    }

    @Test func goldenHourCanBeHidden() {
        let (_, ring) = make(.latin, instant: snapshotInstant,
                             config: Self.always(golden: false, upTo: .nautical))
        #expect(ring.arcs == [civil, naut])
        #expect(ring.tickZone(index: 24, count: 60) == nil)
        let nothing = make(.latin, instant: snapshotInstant,
                           config: Self.always(golden: false, upTo: .noTwilight)).1
        #expect(nothing.arcs.isEmpty)
    }

    @Test func neverNearAndAlwaysModes() {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        let trueNoon = noon.addingTimeInterval(-240 * Self.lon - 60 * eot)
        let decl = SunEphemeris.position(at: trueNoon).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: Self.lat, declRad: decl)
        let sunset = trueNoon.addingTimeInterval(4 * h0 * 60)

        let never = SkyRingConfig(visibility: .never, upTo: .nautical)
        let near = SkyRingConfig(visibility: .nearTwilight, upTo: .nautical)
        let always = SkyRingConfig(visibility: .always, upTo: .nautical)
        #expect(make(.trueSolar, instant: sunset, config: never).1.arcs.isEmpty)
        #expect(make(.trueSolar, instant: trueNoon, config: near).1.arcs.isEmpty)
        #expect(!make(.trueSolar, instant: sunset, config: near).1.arcs.isEmpty)
        #expect(!make(.trueSolar, instant: trueNoon, config: always).1.arcs.isEmpty)
    }

    @Test func solarRingAlignsWithSunset() throws {
        let (state, ring) = make(.trueSolar, instant: snapshotInstant, config: Self.always(upTo: .civil))
        let sunset = try #require(state.sunsetMin)
        let expected = (sunset - 720) / 2
        let gold = try #require(ring.arcs.first { $0.zone == .gold })
        let civil = try #require(ring.arcs.first { $0.zone == .civil })
        #expect(abs(gold.endDeg - expected) <= 1.5)
        #expect(abs(civil.startDeg - expected) <= 1.5)
    }
}
