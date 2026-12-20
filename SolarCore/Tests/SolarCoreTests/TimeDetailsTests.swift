//
//  TimeDetailsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct TimeDetailsTests {
    private let instant = Date(timeIntervalSince1970: 1_797_249_600)

    private func make(_ dial: DialKind, latitude: Double? = 51.47722) -> (TimeDetails, ClockState) {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: latitude,
                               timeZone: TimeZone(identifier: "Europe/London")!, dial: dial)
        let state = ClockCalculator.state(for: input)
        return (TimeDetailsCalculator.details(for: state, input: input), state)
    }

    @Test func offsetsAddUp() {
        let (d, state) = make(.trueSolar)
        #expect(d.civilSeconds == 43_200)
        #expect(d.meanMinusCivilSeconds == 0)
        #expect(d.trueMinusCivilSeconds == d.meanMinusCivilSeconds + d.equationOfTimeSeconds)
        #expect(abs(Double(d.trueMinusCivilSeconds) - state.trueMinusCivilSec) <= 1.5)
        #expect(abs(Double(d.trueSolarSeconds) - state.trueSeconds) <= 2)
    }

    @Test func sunScheduleInTrueSolarTime() {
        let (d, _) = make(.trueSolar)
        #expect(d.reference == .trueSolar)
        #expect(d.sun == .regular(sunriseMin: 484, sunsetMin: 956, lengthMin: 472,
                                  latinDayMin: 39, latinNightMin: 81))
    }

    @Test func sunScheduleInCivilTimeOnLegalDial() {
        let (d, _) = make(.legal)
        #expect(d.reference == .civil)
        #expect(d.sun == .regular(sunriseMin: 478, sunsetMin: 951, lengthMin: 473,
                                  latinDayMin: 39, latinNightMin: 81))
    }

    @Test func latinDialsUseTrueSolarTime() {
        let (d, _) = make(.latinTwoHandsZeroBottom)
        #expect(d.reference == .trueSolar)
        #expect(make(.meanSolar).0.reference == .meanSolar)
    }

    @Test func noLatitudeHasNoSunSchedule() {
        let (d, _) = make(.trueSolar, latitude: nil)
        #expect(d.sun == .unknown)
        #expect(d.altitudeDeg == nil)
    }
}

@Suite struct DetailFormatTests {
    @Test func offsets() {
        #expect(DetailFormat.offset(seconds: -1935) == "\u{2212}32 min 15 s")
        #expect(DetailFormat.offset(seconds: 308) == "+5 min 08 s")
        #expect(DetailFormat.offset(seconds: -1627) == "\u{2212}27 min 07 s")
        #expect(DetailFormat.offset(seconds: -5535) == "\u{2212}1 h 32 min 15 s")
        #expect(DetailFormat.offset(seconds: 0) == "0 min 00 s")
    }

    @Test func clocks() {
        #expect(DetailFormat.clock(seconds: 85_672) == "23:47:52")
        #expect(DetailFormat.clock(seconds: -60) == "23:59:00")
        #expect(DetailFormat.clock(minutes: 462) == "07:42")
    }

    @Test func durations() {
        #expect(DetailFormat.duration(minutes: 516) == "8 h 36 min")
        #expect(DetailFormat.duration(minutes: 480) == "8 h 00 min")
        #expect(DetailFormat.duration(minutes: 43) == "43 min")
    }

    @Test func altitudes() {
        #expect(DetailFormat.altitude(degrees: -66.64) == "\u{2212}66.6°")
        #expect(DetailFormat.altitude(degrees: 12.34) == "12.3°")
        #expect(DetailFormat.altitude(degrees: -0.04) == "0.0°")
    }
}
