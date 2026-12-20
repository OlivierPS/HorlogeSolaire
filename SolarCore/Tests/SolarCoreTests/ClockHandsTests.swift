//
//  ClockHandsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

private func angularDistance(_ a: Double, _ b: Double) -> Double {
    abs(floorMod(a - b + 180, 360) - 180)
}

@Suite struct ClockHandsTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722

    private func state(_ instant: Date, _ dial: DialKind) -> ClockState {
        ClockCalculator.state(for: ClockInput(instant: instant, longitudeDeg: Self.lon,
                                              latitudeDeg: Self.lat, timeZone: Self.london, dial: dial))
    }

    private func trueNoon() -> Date {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-240 * Self.lon - 60 * eot)
    }

    private func sunrise() -> Date {
        let noon = trueNoon()
        let decl = SunEphemeris.position(at: noon).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg,
                                            latDeg: Self.lat, declRad: decl)
        return noon.addingTimeInterval(-4 * h0 * 60)
    }

    @Test func dialKindMappingAndCycle() {
        #expect(DialKind.allCases.count == 7)
        #expect(DialKind.allCases.last == .legal)
        #expect(DialKind.latinIndexZeroBottom.style == .latinIndex)
        #expect(DialKind.latinIndexZeroBottom.latinNoon == .top)
        #expect(DialKind.latinTwoHandsZeroTop.style == .latinTwoHands)
        #expect(DialKind.latinTwoHandsZeroTop.latinNoon == .bottom)
        #expect(DialKind.meanSolar.solarMode == .meanTime)
        #expect(DialKind.legal.style == .solar)
        #expect(DialKind.legal.usesLegalTime)
        #expect(DialKind.meanSolar.usesLegalTime == false)
        #expect(DialKind.trueSolar.previous == .legal)
        #expect(DialKind.legal.next == .trueSolar)
        #expect(DialKind.latinTwoHandsZeroTop.next == .legal)
        #expect(DialKind.legal.previous == .latinTwoHandsZeroTop)
        #expect(DialKind.trueSolar.next.previous == .trueSolar)
    }

    @Test func solarAnglesMatchPrototypeSnapshot() {
        let instant = civilToInstant(year: 2026, month: 12, day: 13, hour: 20, minute: 0, timeZone: Self.london)
        let s = state(instant, .trueSolar)
        // Heure vraie 20:05:40 (cf. ClockStateTests) ; aiguilles à la seconde entière.
        #expect(s.quantizedSeconds == 72_340)
        #expect(s.quantizedSeconds == floor(s.shownSeconds))
        #expect(abs(s.hands.hourDeg! - 242.83333333333334) <= 1e-9)
        #expect(abs(s.hands.minuteDeg - 34.0) <= 1e-9)
    }

    @Test func latinHandsAtTrueNoon() {
        let t = trueNoon()
        let tol = 2.0
        let a = state(t, .latinTwoHandsZeroBottom)
        #expect(angularDistance(a.hands.hourDeg!, 0) <= tol, "0:00 down: noon up")
        #expect(angularDistance(a.hands.minuteDeg, 0) <= tol)
        let b = state(t, .latinTwoHandsZeroTop)
        #expect(angularDistance(b.hands.hourDeg!, 180) <= tol, "0:00 up: noon down")
        let c = state(t, .latinIndexZeroBottom)
        #expect(c.hands.hourDeg == nil)
        #expect(angularDistance(c.hands.minuteDeg, 0) <= tol)
        let d = state(t, .latinIndexZeroTop)
        #expect(angularDistance(d.hands.minuteDeg, 180) <= tol)
    }

    @Test func latinHandsAtSunrise() {
        let t = sunrise()
        let tol = 2.0
        #expect(angularDistance(state(t, .latinTwoHandsZeroBottom).hands.hourDeg!, 180) <= tol,
                "0:00 down: sunrise down")
        #expect(angularDistance(state(t, .latinTwoHandsZeroTop).hands.hourDeg!, 0) <= tol)
        #expect(angularDistance(state(t, .latinIndexZeroBottom).hands.minuteDeg, 180) <= tol)
        #expect(angularDistance(state(t, .latinIndexZeroTop).hands.minuteDeg, 0) <= tol)
    }
}
