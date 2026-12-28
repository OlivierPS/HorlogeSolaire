//
//  SwitchingZeroTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 23.12.2026.
//


//
//  SwitchingZeroTests.swift
//  SolarCore
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct SwitchingZeroTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lat = 51.47722

    private var layout: DialLayout { DialLayout(zeroPosition: .switching) }

    private func trueNoon() -> Date {
        let noon = UTCDate.noon(year: 2026, month: 12, day: 14)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-60 * eot)
    }

    private func halfDaySeconds() -> TimeInterval {
        let decl = SunEphemeris.position(at: trueNoon()).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: Self.lat, declRad: decl)
        return 4 * h0 * 60
    }

    private func input(_ instant: Date, dial: TimeType = .latin, layout: DialLayout) -> ClockInput {
        ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: Self.lat,
                   timeZone: Self.london, timeType: dial, layout: layout)
    }

    private func state(_ instant: Date) -> ClockState {
        ClockCalculator.state(for: input(instant, layout: layout))
    }

    private func zones(_ instant: Date) -> [SkyZone?] {
        let i = input(instant, layout: layout)
        let state = ClockCalculator.state(for: i)
        let config = SkyRingConfig(visibility: .always, showsGoldenHour: true, upTo: .civil)
        return SkyRingCalculator.ring(for: state, input: i, config: config, isExploring: false).zones
    }

    private func distance(_ a: Double, _ b: Double) -> Double {
        let d = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    @Test func originIsBottomByDayAndTopByNight() {
        let noon = trueNoon()
        #expect(state(noon).originDeg == 180)
        #expect(state(noon.addingTimeInterval(12 * 3600)).originDeg == 0)
    }

    @Test func noonIsAtTheTopAndMidnightAtTheBottom() {
        let noon = trueNoon()
        #expect(distance(state(noon).hands.minuteDeg, 0) < 0.5, "midi en haut")
        #expect(distance(state(noon.addingTimeInterval(12 * 3600)).hands.minuteDeg, 180) < 0.5,
                "minuit en bas")
    }

    @Test func originFlipsAtSunriseAndSunset() {
        let noon = trueNoon()
        let half = halfDaySeconds()
        #expect(state(noon.addingTimeInterval(-half - 60)).originDeg == 0, "avant le lever")
        #expect(state(noon.addingTimeInterval(-half + 60)).originDeg == 180, "après le lever")
        #expect(state(noon.addingTimeInterval(half - 60)).originDeg == 180, "avant le coucher")
        #expect(state(noon.addingTimeInterval(half + 60)).originDeg == 0, "après le coucher")
    }

    @Test func switchingIsIgnoredWhereItIsNotALatinTwelveHourChoice() {
        let noon = trueNoon()
        let solar = ClockCalculator.state(for: input(noon, dial: .trueSolar, layout: layout))
        #expect(solar.originDeg == 0, "solaire de 12 h : 12 en haut")
        let latin24 = ClockCalculator.state(
            for: input(noon, layout: DialLayout(cycleHours: .twentyFour, zeroPosition: .switching)))
        #expect(latin24.originDeg == 270, "latin de 24 h : lever à gauche")
    }

    @Test func ringShowsOnlyGoldenHoursWhileTheSunIsUp() {
        let day = zones(trueNoon().addingTimeInterval(1800)).compactMap { $0 }
        #expect(!day.isEmpty)
        #expect(day.allSatisfy { $0 == .gold })
    }

    @Test func ringShowsOnlyTwilightsWhileTheSunIsDown() {
        let night = zones(trueNoon().addingTimeInterval(12 * 3600 + 1800)).compactMap { $0 }
        #expect(!night.isEmpty)
        #expect(night.allSatisfy { [SkyZone.civil, .naut, .astro].contains($0) })
    }

    @Test func ringArcsFollowTheCurrentOrigin() {
        // Jour : zéro en bas. Le coucher est juste avant 180°, le lever juste après : deux heures dorées.
        let day = zones(trueNoon().addingTimeInterval(1800))
        #expect(day[179] == .gold, "juste avant le coucher, en bas")
        #expect(day[180] == .gold, "juste après le lever, en bas")
        // Nuit : zéro en haut. Le lever est juste avant 0°, le coucher juste après : deux crépuscules.
        let night = zones(trueNoon().addingTimeInterval(12 * 3600 + 1800))
        #expect(night[359] == .civil, "juste avant le lever, en haut")
        #expect(night[0] == .civil, "juste après le coucher, en haut")
    }
}
