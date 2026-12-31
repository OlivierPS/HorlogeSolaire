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

    /// 13 décembre, 20:00 : nuit (le Soleil s’est couché vers 15:53).
    private var snapshotInstant: Date {
        civilToInstant(year: 2026, month: 12, day: 13, hour: 20, minute: 0, timeZone: Self.london)
    }

    /// 13 décembre, midi : plein jour.
    private var noonInstant: Date {
        civilToInstant(year: 2026, month: 12, day: 13, hour: 12, minute: 0, timeZone: Self.london)
    }

    private func make(_ timeType: TimeType, instant: Date, config: SkyRingConfig,
                      exploring: Bool = false) -> (ClockState, SkyRing) {
        let input = ClockInput(instant: instant, longitudeDeg: Self.lon, latitudeDeg: Self.lat,
                               timeZone: Self.london, timeType: timeType)
        let state = ClockCalculator.state(for: input)
        return (state, SkyRingCalculator.ring(for: state, input: input, config: config, isExploring: exploring))
    }

    private static func always(golden: Bool = true, upTo: TwilightLimit) -> SkyRingConfig {
        SkyRingConfig(visibility: .always, showsGoldenHour: golden, upTo: upTo)
    }

    // Latin de 12 h, de nuit : le coucher est à 180° (heure latine 12), le lever aussi (heure 24).
    private let dawnNaut = RingArc(startDeg: 149, endDeg: 165, zone: .naut)
    private let twilightCivil = RingArc(startDeg: 165, endDeg: 195, zone: .civil)
    private let duskNaut = RingArc(startDeg: 195, endDeg: 211, zone: .naut)

    @Test func latinNightArcsShowBothTwilights() {
        let (state, ring) = make(.latin, instant: snapshotInstant, config: Self.always(upTo: .nautical))
        #expect((state.tau ?? 0) >= 12)
        #expect(ring.zones.count == 360)
        #expect(ring.arcs == [dawnNaut, twilightCivil, duskNaut])
    }

    @Test func latinNightTickZones() {
        let (_, ring) = make(.latin, instant: snapshotInstant, config: Self.always(upTo: .nautical))
        for i in 22...25 { #expect(ring.tickZone(index: i, count: 60) == nil) }
        #expect(ring.tickZone(index: 26, count: 60) == .naut)
        #expect(ring.tickZone(index: 27, count: 60) == .naut)
        #expect(ring.tickZone(index: 28, count: 60) == .civil)
        #expect(ring.tickZone(index: 29, count: 60) == .civil)
        #expect(ring.tickZone(index: 30, count: 60) == nil)
        #expect(ring.tickZone(index: 31, count: 60) == .civil)
        #expect(ring.tickZone(index: 32, count: 60) == .civil)
        #expect(ring.tickZone(index: 33, count: 60) == .naut)
        #expect(ring.tickZone(index: 34, count: 60) == .naut)
        #expect(ring.tickZone(index: 36, count: 60) == nil, "la nuit n’est jamais dessinée")
    }

    @Test func latinNightShowsNoGoldenHour() {
        let (_, ring) = make(.latin, instant: snapshotInstant, config: Self.always(upTo: .nautical))
        #expect(ring.zones.contains { $0 == .gold } == false)
        #expect(ring.zones[180] == .civil)
        #expect(ring.zones[179] == .civil)
    }

    @Test func latinDayShowsBothGoldenHours() {
        let (state, ring) = make(.latin, instant: noonInstant, config: Self.always(upTo: .nautical))
        #expect((state.tau ?? 24) < 12)
        #expect(ring.zones[180] == .gold)
        #expect(ring.zones[179] == .gold)
        #expect(ring.zones.compactMap { $0 }.allSatisfy { $0 == .gold })
    }

    @Test func upToChoosesTheDarkestTwilight() {
        func arcs(_ upTo: TwilightLimit, golden: Bool = true) -> [RingArc] {
            make(.latin, instant: snapshotInstant, config: Self.always(golden: golden, upTo: upTo)).1.arcs
        }
        #expect(arcs(.noTwilight).isEmpty)
        #expect(arcs(.civil) == [twilightCivil])
        #expect(arcs(.nautical) == [dawnNaut, twilightCivil, duskNaut])
        let astro = arcs(.astronomical)
        #expect(astro.count == 5)
        #expect(astro.first?.zone == .astro)
        #expect(astro.first?.endDeg == 149)
        #expect(Array(astro.dropFirst().prefix(3)) == [dawnNaut, twilightCivil, duskNaut])
        #expect(astro.last?.zone == .astro)
        #expect(astro.last?.startDeg == 211)
    }

    @Test func upToNoTwilightKeepsOnlyGoldenHourByDay() {
        let (_, ring) = make(.latin, instant: noonInstant, config: Self.always(upTo: .noTwilight))
        #expect(!ring.arcs.isEmpty)
        #expect(ring.arcs.allSatisfy { $0.zone == .gold })
    }

    @Test func goldenHourCanBeHidden() {
        let (_, ring) = make(.latin, instant: snapshotInstant,
                             config: Self.always(golden: false, upTo: .nautical))
        #expect(ring.arcs == [dawnNaut, twilightCivil, duskNaut])
        let day = make(.latin, instant: noonInstant,
                       config: Self.always(golden: false, upTo: .nautical)).1
        #expect(day.arcs.isEmpty)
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
