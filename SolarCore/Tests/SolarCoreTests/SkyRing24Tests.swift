//
//  SkyRing24Tests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 22.12.2026.
//


//
//  SkyRing24Tests.swift
//  SolarCore
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRing24Tests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lat = 51.47722
    static let polarLat = 80.0

    private func trueNoon() -> Date {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-60 * eot)
    }

    private func halfDaySeconds(lat: Double) -> TimeInterval {
        let decl = SunEphemeris.position(at: trueNoon()).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: lat, declRad: decl)
        return 4 * h0 * 60
    }

    private func make(_ instant: Date, lat: Double = SkyRing24Tests.lat, style: DialStyle,
                      mode: RingMode, golden: Bool = true, night: Bool = true)
        -> (ClockState, ClockInput, SkyRing) {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: lat,
                               timeZone: Self.london, style: style, cycleHours: .twentyFour)
        let state = ClockCalculator.state(for: input)
        let ring = SkyRingCalculator.ring(
            for: state, input: input, mode: mode, dateIsFixed: false,
            options: RingOptions(showGoldenHour: golden, showNight: night))
        return (state, input, ring)
    }

    @Test func solarRingMatchesHandOrigin() {
        let (state, input, ring) = make(trueNoon(), style: .solar, mode: .always)
        #expect(input.resolvedZeroPosition == .bottom)
        for j in 0..<360 {
            let zone = SkyZones.zone(trueMin: Double(4 * j + 2), latDeg: Self.lat,
                                     declRad: state.declRad, night: input.night)
            let shown: SkyZone? = zone == .day ? nil : zone
            #expect(ring.zones[(j + 180) % 360] == shown, "j = \(j)")
        }
        #expect(ring.zones[180] != nil, "minuit en bas : nuit")
        #expect(ring.zones[0] == nil, "midi en haut : jour")
    }

    @Test func latinRingIsAnchoredOnSunriseAtLeft() {
        let (_, _, ring) = make(trueNoon(), style: .latinIndex, mode: .always, golden: false, night: false)
        #expect(ring.zones[269] != nil, "juste avant le lever : crépuscule")
        #expect(ring.zones[270] == nil, "juste après le lever : jour")
        #expect(ring.zones[89] == nil, "juste avant le coucher : jour")
        #expect(ring.zones[90] != nil, "juste après le coucher : crépuscule")
    }

    @Test func polarFallbackRingEqualsSolarRing() {
        let latin = make(trueNoon(), lat: Self.polarLat, style: .latinIndex, mode: .always)
        let solar = make(trueNoon(), lat: Self.polarLat, style: .solar, mode: .always)
        #expect(latin.0.effectiveStyle == .solar)
        #expect(latin.2 == solar.2)
    }

    @Test func nearModeShowsOnlyTheCurrentWindow() {
        let noon = trueNoon()
        #expect(make(noon, style: .solar, mode: .near).2.zones.allSatisfy { $0 == nil }, "midi : rien")
        let half = halfDaySeconds(lat: Self.lat)
        let beforeSunrise = noon.addingTimeInterval(-half - 20 * 60)
        let ring = make(beforeSunrise, style: .solar, mode: .near).2
        let sunriseMin = 720 - half / 60
        let morningSlot = (Int((sunriseMin - 20) / 4) + 180) % 360
        #expect(ring.zones[morningSlot] != nil, "l’arc de l’aube est affiché")
        let eveningSlot = (Int(1020.0 / 4) + 180) % 360
        #expect(ring.zones[eveningSlot] == nil, "l’arc du crépuscule n’est pas affiché")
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
