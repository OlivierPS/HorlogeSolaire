//
//  SkyRing24Tests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 22.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRing24Tests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lat = 51.47722

    private static let everything = SkyRingConfig(visibility: .always, showsGoldenHour: true,
                                                  upTo: .astronomical)

    private func trueNoon() -> Date {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-60 * eot)
    }

    private func make(_ instant: Date, style: DialStyle, config: SkyRingConfig)
        -> (ClockState, ClockInput, SkyRing) {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: Self.lat,
                               timeZone: Self.london, style: style, cycleHours: .twentyFour)
        let state = ClockCalculator.state(for: input)
        let ring = SkyRingCalculator.ring(for: state, input: input, config: config, isExploring: false)
        return (state, input, ring)
    }

    @Test func solarRingMatchesHandOrigin() {
        let (state, input, ring) = make(trueNoon(), style: .solar, config: Self.everything)
        #expect(input.resolvedZeroPosition == .bottom)
        for j in 0..<360 {
            let zone = SkyZones.zone(trueMin: Double(4 * j + 2), latDeg: Self.lat, declRad: state.declRad)
            let shown: SkyZone? = Self.everything.shows(zone) ? zone : nil
            #expect(ring.zones[(j + 180) % 360] == shown, "j = \(j)")
        }
        #expect(ring.zones[180] == nil, "minuit en bas : la nuit n’est pas dessinée")
        #expect(ring.zones[0] == nil, "midi en haut : jour")
    }

    @Test func latinRingIsAnchoredOnSunriseAtLeft() {
        let config = SkyRingConfig(visibility: .always, showsGoldenHour: false, upTo: .civil)
        let (_, _, ring) = make(trueNoon(), style: .latinIndex, config: config)
        #expect(ring.zones[269] != nil, "juste avant le lever : crépuscule")
        #expect(ring.zones[270] == nil, "juste après le lever : jour")
        #expect(ring.zones[89] == nil, "juste avant le coucher : jour")
        #expect(ring.zones[90] != nil, "juste après le coucher : crépuscule")
    }

    @Test func tickZoneHonoursHoursPerTurn() {
        var zones = [SkyZone?](repeating: nil, count: 360)
        zones[18] = .night
        let ring = SkyRing(zones: zones)
        #expect(ring.tickZone(index: 6, count: 120, hoursPerTurn: 24) == .night)
        #expect(ring.tickZone(index: 5, count: 120, hoursPerTurn: 24) == nil, "graduation d’heure")
        #expect(ring.tickZone(index: 6, count: 120) == .night, "défaut : 12 h")
        #expect(ring.tickZone(index: 10, count: 120) == nil)
    }
}
