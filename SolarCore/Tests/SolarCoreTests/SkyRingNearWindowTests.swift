//
//  SkyRingNearWindowTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 19.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRingNearWindowTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lon = 0.0
    static let lat = 51.47722
    private let tolerance = 2.0

    private let trueNoon: Date
    private let decl: Double

    init() {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        trueNoon = noon.addingTimeInterval(-240 * Self.lon - 60 * eot)
        decl = SunEphemeris.position(at: trueNoon).declRad
    }

    private func hourAngle(_ altDeg: Double) -> Double {
        SolarGeometry.hourAngleDeg(altDeg: altDeg, latDeg: Self.lat, declRad: decl)
    }

    /// L’anneau est-il visible `minutes` après le midi vrai (négatif = avant) ?
    private func isShown(_ minutes: Double, night: NightSetting, golden: Bool) -> Bool {
        let input = ClockInput(instant: trueNoon.addingTimeInterval(minutes * 60),
                               longitudeDeg: Self.lon, latitudeDeg: Self.lat,
                               timeZone: Self.london, night: night, dial: .trueSolar)
        let state = ClockCalculator.state(for: input)
        let ring = SkyRingCalculator.ring(for: state, input: input, mode: .near, dateIsFixed: false,
                                          options: RingOptions(showGoldenHour: golden, showNight: true))
        return !ring.arcs.isEmpty
    }

    private func dayEdge(golden: Bool) -> Double {
        golden ? SolarConstants.goldenMaxDeg : SolarConstants.horizonDeg
    }

    @Test func morningStartsThirtyMinutesBeforeTheChosenNightLimit() {
        for night in NightSetting.allCases {
            let start = -4 * hourAngle(night.thresholdDeg) - 30
            #expect(!isShown(start - tolerance, night: night, golden: true), "\(night) avant")
            #expect(isShown(start + tolerance, night: night, golden: true), "\(night) après")
        }
    }

    @Test func morningEndsRightAfterTheLastVisibleIndicator() {
        for golden in [true, false] {
            let end = -4 * hourAngle(dayEdge(golden: golden))
            #expect(isShown(end - tolerance, night: .civil, golden: golden), "golden=\(golden) avant")
            #expect(!isShown(end + tolerance, night: .civil, golden: golden), "golden=\(golden) après")
        }
    }

    @Test func eveningStartsThirtyMinutesBeforeTheFirstVisibleIndicator() {
        for golden in [true, false] {
            let start = 4 * hourAngle(dayEdge(golden: golden)) - 30
            #expect(!isShown(start - tolerance, night: .civil, golden: golden), "golden=\(golden) avant")
            #expect(isShown(start + tolerance, night: .civil, golden: golden), "golden=\(golden) après")
        }
    }

    @Test func eveningEndsRightAfterTheChosenNightLimit() {
        for night in NightSetting.allCases {
            let end = 4 * hourAngle(night.thresholdDeg)
            #expect(isShown(end - tolerance, night: night, golden: true), "\(night) avant")
            #expect(!isShown(end + tolerance, night: night, golden: true), "\(night) après")
        }
    }
}
