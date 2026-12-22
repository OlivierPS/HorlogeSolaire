//
//  ClockCycleTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 22.12.2026.
//


//
//  ClockCycleTests.swift
//  SolarCore
//

import Foundation
import Testing
@testable import SolarCore

private func angularDistance(_ a: Double, _ b: Double) -> Double {
    abs(floorMod(a - b + 180, 360) - 180)
}

@Suite struct ClockCycleTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lat = 51.47722
    static let polarLat = 80.0
    static let tol = 2.0

    private func trueNoon() -> Date {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-60 * eot)
    }

    /// Demi-durée du jour en secondes à cette latitude (14 décembre).
    private func halfDay(lat: Double) -> TimeInterval {
        let decl = SunEphemeris.position(at: trueNoon()).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: lat, declRad: decl)
        return 4 * h0 * 60
    }

    private func state(_ instant: Date, lat: Double = ClockCycleTests.lat, style: DialStyle,
                       cycle: CycleHours = .twelve, zero: ZeroPosition? = nil,
                       noon: LatinNoon = .bottom) -> ClockState {
        ClockCalculator.state(for: ClockInput(
            instant: instant, longitudeDeg: 0, latitudeDeg: lat, timeZone: Self.london,
            style: style, latinNoon: noon, cycleHours: cycle, zeroPosition: zero))
    }

    @Test func explicitZeroMatchesLegacyDials() {
        let t = trueNoon().addingTimeInterval(1_234)
        for dial in DialKind.allCases {
            let legacy = ClockCalculator.state(for: ClockInput(
                instant: t, longitudeDeg: 0, latitudeDeg: Self.lat, timeZone: Self.london, dial: dial))
            let zero: ZeroPosition = dial.style == .solar ? .top : (dial.latinNoon == .top ? .bottom : .top)
            let explicit = ClockCalculator.state(for: ClockInput(
                instant: t, longitudeDeg: 0, latitudeDeg: Self.lat, timeZone: Self.london,
                night: .civil, style: dial.style, solarMode: dial.solarMode, latinNoon: dial.latinNoon,
                usesLegalTime: dial.usesLegalTime, cycleHours: .twelve, zeroPosition: zero))
            #expect(legacy.hands == explicit.hands, "\(dial)")
        }
    }

    @Test func solarTwelveHourZeroRightRotatesQuarterTurn() {
        let s = state(trueNoon(), style: .solar, zero: .right)
        #expect(angularDistance(s.hands.hourDeg!, 90) <= Self.tol)
    }

    @Test func solarTwentyFourHourAngles() {
        let noon = trueNoon()
        func angle(_ offset: TimeInterval, _ zero: ZeroPosition? = nil) -> Double {
            let s = state(noon.addingTimeInterval(offset), style: .solar, cycle: .twentyFour, zero: zero)
            #expect(s.hands.hourDeg == nil, "une seule aiguille")
            return s.hands.minuteDeg
        }
        #expect(angularDistance(angle(0), 0) <= Self.tol, "midi en haut")
        #expect(angularDistance(angle(43_200), 180) <= Self.tol, "00:00 en bas")
        #expect(angularDistance(angle(-21_600), 270) <= Self.tol, "06:00 à gauche")
        #expect(angularDistance(angle(21_600), 90) <= Self.tol, "18:00 à droite")
        #expect(angularDistance(angle(0, .top), 180) <= Self.tol, "00:00 en haut : midi en bas")
    }

    @Test func latinTwentyFourHourAngles() {
        let noon = trueNoon()
        let half = halfDay(lat: Self.lat)
        func angle(_ offset: TimeInterval) -> Double {
            let s = state(noon.addingTimeInterval(offset), style: .latinIndex, cycle: .twentyFour)
            #expect(s.effectiveStyle == .latinIndex)
            #expect(s.hands.hourDeg == nil)
            return s.hands.minuteDeg
        }
        #expect(angularDistance(angle(0), 0) <= Self.tol, "midi en haut")
        #expect(angularDistance(angle(-half), 270) <= Self.tol, "lever à gauche")
        #expect(angularDistance(angle(half), 90) <= Self.tol, "coucher à droite")
        #expect(angularDistance(angle(43_200), 180) <= Self.tol, "milieu de la nuit en bas")
    }

    @Test func polarFallbackKeepsNoonOnTop() {
        let noon = trueNoon()
        let s24 = state(noon, lat: Self.polarLat, style: .latinIndex, cycle: .twentyFour)
        #expect(s24.effectiveStyle == .solar)
        #expect(s24.hands.hourDeg == nil)
        #expect(angularDistance(s24.hands.minuteDeg, 0) <= Self.tol, "midi reste en haut")
        let night = state(noon.addingTimeInterval(43_200), lat: Self.polarLat,
                          style: .latinIndex, cycle: .twentyFour)
        #expect(angularDistance(night.hands.minuteDeg, 180) <= Self.tol)
    }

    @Test func polarFallbackTwelveHourIsUnchanged() {
        for noonSetting in [LatinNoon.top, .bottom] {
            let s = state(trueNoon(), lat: Self.polarLat, style: .latinTwoHands, noon: noonSetting)
            #expect(s.effectiveStyle == .solar)
            #expect(angularDistance(s.hands.hourDeg!, 0) <= Self.tol, "12 en haut, comme avant")
        }
    }
}
