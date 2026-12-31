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

    private func state(_ instant: Date, _ timeType: TimeType, zero: ZeroPosition? = nil) -> ClockState {
        ClockCalculator.state(for: ClockInput(instant: instant, longitudeDeg: Self.lon,
                                              latitudeDeg: Self.lat, timeZone: Self.london, timeType: timeType,
                                              layout: DialLayout(zeroPosition: zero)))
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

    @Test func timeTypeMappingAndCycle() {
        #expect(TimeType.allCases.count == 4)
        #expect(TimeType.allCases.last == .legal)
        #expect(TimeType.latin.style == .latinIndex)
        #expect(TimeType.meanSolar.solarMode == .meanTime)
        #expect(TimeType.legal.style == .solar)
        #expect(TimeType.legal.usesLegalTime)
        #expect(TimeType.meanSolar.usesLegalTime == false)
        #expect(TimeType.trueSolar.previous == .legal)
        #expect(TimeType.legal.next == .trueSolar)
        #expect(TimeType.latin.next == .legal)
        #expect(TimeType.legal.previous == .latin)
        #expect(TimeType.trueSolar.next.previous == .trueSolar)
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

    @Test func latinHandAtTrueNoon() {
        let t = trueNoon()
        let tol = 2.0
        let bottom = state(t, .latin)
        #expect(bottom.hands.hourDeg == nil)
        #expect(angularDistance(bottom.hands.minuteDeg, 0) <= tol, "0:00 down: noon up")
        let top = state(t, .latin, zero: .top)
        #expect(top.hands.hourDeg == nil)
        #expect(angularDistance(top.hands.minuteDeg, 180) <= tol, "0:00 up: noon down")
    }

    @Test func latinHandAtSunrise() {
        let t = sunrise()
        let tol = 2.0
        #expect(angularDistance(state(t, .latin).hands.minuteDeg, 180) <= tol, "0:00 down: sunrise down")
        #expect(angularDistance(state(t, .latin, zero: .top).hands.minuteDeg, 0) <= tol)
    }
}
