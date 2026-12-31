//
//  DialPhaseTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct DialPhaseTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lat = 51.47722

    private func trueNoon(month: Int, day: Int) -> Date {
        let noon = UTCDate.noon(year: 2026, month: month, day: day)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-60 * eot)
    }

    private func context(_ instant: Date, lat: Double? = DialPhaseTests.lat,
                         timeType: TimeType = .trueSolar) -> (ClockState, ClockInput) {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: lat,
                               timeZone: Self.london, timeType: timeType)
        return (ClockCalculator.state(for: input), input)
    }

    private func phase(_ instant: Date, _ startsAt: NightStart, lat: Double? = DialPhaseTests.lat,
                       timeType: TimeType = .trueSolar) -> DialPhase? {
        let (state, input) = context(instant, lat: lat, timeType: timeType)
        return DialPhase.resolve(state: state, input: input, startsAt: startsAt)
    }

    @Test func thresholds() {
        #expect(NightStart.sunriseSunset.thresholdDeg == SolarConstants.horizonDeg)
        #expect(NightStart.civil.thresholdDeg == -6)
        #expect(NightStart.nautical.thresholdDeg == -12)
        #expect(NightStart.astronomical.thresholdDeg == -18)
        #expect(NightStart.allCases.map(\.rawValue) == ["sunriseSunset", "civil", "nautical", "astronomical"])
    }

    @Test func sunriseAndSunsetEqualsTheGeometricDaytime() {
        let noon = trueNoon(month: 12, day: 14)
        for timeType in TimeType.allCases {
            for k in -36...36 {
                let instant = noon.addingTimeInterval(Double(k) * 1200)
                let (state, _) = context(instant, timeType: timeType)
                let expected: DialPhase = state.isDaytime == true ? .day : .night
                #expect(phase(instant, .sunriseSunset, timeType: timeType) == expected, "\(timeType), k \(k)")
            }
        }
    }

    @Test(arguments: [NightStart.civil, .nautical, .astronomical])
    func boundariesFollowTheThreshold(startsAt: NightStart) {
        let noon = trueNoon(month: 12, day: 14)
        let decl = SunEphemeris.position(at: noon).declRad
        let h = SolarGeometry.hourAngleDeg(altDeg: startsAt.thresholdDeg, latDeg: Self.lat, declRad: decl)
        let half = 4 * h * 60
        #expect(phase(noon.addingTimeInterval(-half - 120), startsAt) == .night, "avant le début du jour")
        #expect(phase(noon.addingTimeInterval(-half + 120), startsAt) == .day, "après le début du jour")
        #expect(phase(noon.addingTimeInterval(half - 120), startsAt) == .day, "avant le début de la nuit")
        #expect(phase(noon.addingTimeInterval(half + 120), startsAt) == .night, "après le début de la nuit")
    }

    @Test(arguments: [0.0, 35.0, 46.5, 60.0, 69.0, 80.0])
    func thresholdsAreNested(lat: Double) {
        for (month, day) in [(3, 20), (6, 21), (12, 21)] {
            let noon = trueNoon(month: month, day: day)
            for k in -36...36 {
                let instant = noon.addingTimeInterval(Double(k) * 1200)
                let (state, input) = context(instant, lat: lat)
                func isDay(_ start: NightStart) -> Bool {
                    DialPhase.resolve(state: state, input: input, startsAt: start) == .day
                }
                let sunrise = isDay(.sunriseSunset)
                let civil = isDay(.civil)
                let nautical = isDay(.nautical)
                let astro = isDay(.astronomical)
                #expect(!sunrise || civil, "lat \(lat) \(month)/\(day) k \(k)")
                #expect(!civil || nautical, "lat \(lat) \(month)/\(day) k \(k)")
                #expect(!nautical || astro, "lat \(lat) \(month)/\(day) k \(k)")
            }
        }
    }

    @Test func latinIgnoresTheSetting() {
        let noon = trueNoon(month: 12, day: 14)
        let decl = SunEphemeris.position(at: noon).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: Self.lat, declRad: decl)
        let afterSunset = noon.addingTimeInterval(4 * h0 * 60 + 1800)
        for startsAt in NightStart.allCases {
            #expect(phase(afterSunset, startsAt, timeType: .latin) == .night, "\(startsAt)")
            #expect(phase(noon, startsAt, timeType: .latin) == .day, "\(startsAt)")
        }
        #expect(phase(afterSunset, .astronomical, timeType: .trueSolar) == .day, "un solaire suit le réglage")
    }

    @Test func noLatitudeGivesNoPhase() {
        let noon = trueNoon(month: 12, day: 14)
        for startsAt in NightStart.allCases {
            #expect(phase(noon, startsAt, lat: nil) == nil)
        }
    }

    @Test func polarCases() {
        // 80° N au solstice de décembre : à midi le Soleil est à environ −13°.
        let winterNoon = trueNoon(month: 12, day: 21)
        #expect(phase(winterNoon, .sunriseSunset, lat: 80) == .night)
        #expect(phase(winterNoon, .civil, lat: 80) == .night)
        #expect(phase(winterNoon, .nautical, lat: 80) == .night)
        #expect(phase(winterNoon, .astronomical, lat: 80) == .day)
        let winterMidnight = winterNoon.addingTimeInterval(12 * 3600)
        for startsAt in NightStart.allCases {
            #expect(phase(winterMidnight, startsAt, lat: 80) == .night)
        }
        // 80° N au solstice de juin : le Soleil reste à plus de 13° d’altitude.
        let summerMidnight = trueNoon(month: 6, day: 21).addingTimeInterval(12 * 3600)
        for startsAt in NightStart.allCases {
            #expect(phase(summerMidnight, startsAt, lat: 80) == .day)
        }
    }

    @Test func onlyTheLatinDialHasNoNightChoice() {
        #expect(TimeType.allCases.filter { !$0.allowsNightStartChoice } == [.latin])
    }
}
