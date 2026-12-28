//
//  SkyRingOpacityTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//


//
//  SkyRingOpacityTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRingOpacityTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let lat = 51.47722

    // MARK: - Aides

    private func trueNoon(month: Int, day: Int) -> Date {
        let noon = UTCDate.noon(year: 2026, month: month, day: day)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-60 * eot)
    }

    private func declRad(month: Int, day: Int) -> Double {
        SunEphemeris.position(at: UTCDate.noon(year: 2026, month: month, day: day)).declRad
    }

    private func context(_ instant: Date, lat: Double = SkyRingOpacityTests.lat,
                         layout: DialLayout = DialLayout()) -> (ClockState, ClockInput) {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: lat,
                               timeZone: Self.london, timeType: .trueSolar, layout: layout)
        return (ClockCalculator.state(for: input), input)
    }

    private func opacity(_ instant: Date, lat: Double = SkyRingOpacityTests.lat,
                         config: SkyRingConfig, fixed: Bool = false) -> Double {
        let (state, input) = context(instant, lat: lat)
        return SkyRingOpacity.opacity(for: state, input: input, config: config, isExploring: fixed)
    }

    /// Évènements du soir à Londres le 14 décembre : début de la zone de transition et coucher.
    private func eveningEdges(config: SkyRingConfig) -> (start: Double, end: Double)? {
        let decl = declRad(month: 12, day: 14)
        let transitions = SkyTransitions.transitions(latDeg: Self.lat, declRad: decl, config: config)
        guard let evening = transitions.first(where: { $0.start > 720 && $0.end < 1440 }) else { return nil }
        return (evening.start, evening.end)
    }

    // MARK: - Forme du fondu

    @Test func rampGeometry() {
        let transitions = [SkyTransition(start: 1000, end: 1100)]
        func at(_ minute: Double) -> Double {
            SkyRingOpacity.opacity(transitions: transitions, at: minute, transitionDurationMinutes: 30)
        }
        #expect(at(900) == 0)
        #expect(at(970) == 0)
        #expect(abs(at(985) - 0.5) < 1e-9)
        #expect(at(1000) == 1)
        #expect(at(1050) == 1)
        #expect(at(1100) == 1)
        #expect(abs(at(1115) - 0.5) < 1e-9)
        #expect(at(1130) == 0)
        #expect(at(1200) == 0)
    }

    @Test func rampsAreMonotonic() {
        let transitions = [SkyTransition(start: 1000, end: 1100)]
        var previous = 0.0
        var minute = 970.0
        while minute <= 1000 {
            let value = SkyRingOpacity.opacity(transitions: transitions, at: minute, transitionDurationMinutes: 30)
            #expect(value >= previous)
            previous = value
            minute += 1
        }
        while minute <= 1130 {
            let value = SkyRingOpacity.opacity(transitions: transitions, at: minute, transitionDurationMinutes: 30)
            #expect(value <= previous)
            previous = value
            minute += 1
        }
    }

    @Test func overlappingWindowsTakeTheMaximum() {
        let transitions = [SkyTransition(start: 1000, end: 1010), SkyTransition(start: 1050, end: 1060)]
        let value = SkyRingOpacity.opacity(transitions: transitions, at: 1030, transitionDurationMinutes: 30)
        #expect(abs(value - SkyRingOpacity.smooth(1.0 / 3)) < 1e-9)
        #expect(SkyRingOpacity.opacity(transitions: transitions, at: 1005, transitionDurationMinutes: 30) == 1)
        #expect(SkyRingOpacity.opacity(transitions: transitions, at: 1055, transitionDurationMinutes: 30) == 1)
    }

    @Test func noTransitionMeansZero() {
        #expect(SkyRingOpacity.opacity(transitions: [], at: 720, transitionDurationMinutes: 30) == 0)
    }

    // MARK: - Continuité (six latitudes, équinoxe et solstices)

    @Test(arguments: SkyTransitionsTests.latitudes)
    func opacityIsContinuousAndPeriodic(lat: Double) {
        for (month, day) in [(3, 20), (6, 21), (12, 21)] {
            let decl = declRad(month: month, day: day)
            for transitionDuration in [RingTransitionDuration.tenMinutes, .sixtyMinutes] {
                for upTo in [TwilightLimit.civil, .astronomical] {
                    let config = SkyRingConfig(transitionDuration: transitionDuration, upTo: upTo)
                    let transitions = SkyTransitions.transitions(latDeg: lat, declRad: decl, config: config)
                    func at(_ minute: Double) -> Double {
                        SkyRingOpacity.opacity(transitions: transitions, at: minute, transitionDurationMinutes: transitionDuration.minutes)
                    }
                    var previous = at(0)
                    var worst = 0.0
                    var minute = 0.5
                    while minute < 1440 {
                        let value = at(minute)
                        worst = max(worst, abs(value - previous))
                        previous = value
                        minute += 0.5
                    }
                    let bound = 1.5 * 0.5 / transitionDuration.minutes + 1e-9
                    #expect(worst <= bound, "lat \(lat), \(month)/\(day), \(transitionDuration), \(upTo) : saut \(worst)")
                    #expect(abs(at(1440 - 1e-6) - at(0)) < 1e-4,
                            "lat \(lat), \(month)/\(day) : minuit non périodique")
                }
            }
        }
    }

    @Test func opacityIsContinuousAcrossTrueMidnight() {
        // 60° N en juin : le Soleil descend à environ −6,6° ; autour de minuit, les deux
        // fenêtres de fondu de 60 min se rejoignent ou se chevauchent.
        let midnight = trueNoon(month: 6, day: 21).addingTimeInterval(12 * 3600)
        let config = SkyRingConfig(transitionDuration: .sixtyMinutes, upTo: .civil)
        let before = opacity(midnight.addingTimeInterval(-1), lat: 60, config: config)
        let after = opacity(midnight.addingTimeInterval(1), lat: 60, config: config)
        #expect(abs(before - after) < 0.01)
        #expect(before > 0, "minuit : dans la zone ou dans un fondu")
    }

    // MARK: - Modes et cas limites

    @Test func neverGivesZeroInRealTimeAndOneInExploration() {
        let noon = trueNoon(month: 12, day: 14)
        let never = SkyRingConfig(visibility: .never)
        #expect(opacity(noon, config: never) == 0)
        #expect(opacity(noon, config: never, fixed: true) == 1, "exploration : comme Always")
    }

    @Test func missingLatitudeGivesZero() {
        let input = ClockInput(instant: trueNoon(month: 12, day: 14), longitudeDeg: 0, latitudeDeg: nil,
                               timeZone: Self.london, timeType: .trueSolar, layout: DialLayout())
        let state = ClockCalculator.state(for: input)
        #expect(SkyRingOpacity.opacity(for: state, input: input, config: .standard, isExploring: false) == 0)
        #expect(SkyRingOpacity.opacity(for: state, input: input, config: .standard, isExploring: true) == 0)
    }

    @Test func alwaysAndFixedDateGiveOne() {
        let noon = trueNoon(month: 12, day: 14)
        #expect(opacity(noon, config: SkyRingConfig(visibility: .always)) == 1)
        #expect(opacity(noon, config: .standard) == 0, "Near, midi : hors fenêtre")
        #expect(opacity(noon, config: .standard, fixed: true) == 1, "date fixée : comme Always")
    }

    @Test func polarDayHasNoOpacityEvenInAlwaysMode() {
        let noon = trueNoon(month: 6, day: 21)
        #expect(opacity(noon, lat: 80, config: SkyRingConfig(visibility: .always, upTo: .astronomical)) == 0)
        #expect(opacity(noon, lat: 80, config: .standard, fixed: true) == 0)
    }

    @Test func midnightSunKeepsTheRingVisibleAroundMidnight() {
        let noon = trueNoon(month: 6, day: 21)
        let midnight = noon.addingTimeInterval(12 * 3600)
        #expect(opacity(midnight, lat: 69, config: .standard) == 1)
        #expect(opacity(noon, lat: 69, config: .standard) == 0, "plein jour")
    }

    @Test func polarNightShowsTheRingAroundNoonOnly() {
        let noon = trueNoon(month: 12, day: 21)
        let config = SkyRingConfig(upTo: .astronomical)
        #expect(opacity(noon, lat: 80, config: config) == 1)
        #expect(opacity(noon.addingTimeInterval(12 * 3600), lat: 80, config: config) == 0)
    }

    // MARK: - Fondu réel du soir

    @Test func eveningFadeEndsAtTheStartOfGoldenHour() throws {
        let edges = try #require(eveningEdges(config: .standard))
        let noon = trueNoon(month: 12, day: 14)
        func at(_ minute: Double) -> Double {
            opacity(noon.addingTimeInterval((minute - 720) * 60), config: .standard)
        }
        #expect(at(edges.start - 40) == 0)
        #expect(abs(at(edges.start - 15) - 0.5) < 0.02, "mi-fondu : X = 30 min")
        #expect(at(edges.start + 1) == 1)
        #expect(at(edges.end - 1) == 1)
        #expect(abs(at(edges.end + 15) - 0.5) < 0.02)
        #expect(at(edges.end + 40) == 0)
    }

    @Test func withoutGoldenHourTheFadeEndsAtSunset() throws {
        let config = SkyRingConfig(showsGoldenHour: false, upTo: .civil)
        let edges = try #require(eveningEdges(config: config))
        let noon = trueNoon(month: 12, day: 14)
        let half = 4 * SolarGeometry.hourAngleDeg(
            altDeg: SolarConstants.horizonDeg, latDeg: Self.lat,
            declRad: declRad(month: 12, day: 14))
        #expect(abs(edges.start - (720 + half)) < 0.01, "début de la zone = coucher")
        let value = opacity(noon.addingTimeInterval((edges.start - 15 - 720) * 60), config: config)
        #expect(abs(value - 0.5) < 0.02)
    }

    // MARK: - Résultat complet

    @Test func frameIsHiddenWhenTheRingHasNothingToDraw() {
        let noon = trueNoon(month: 12, day: 14)
        let (noonState, noonInput) = context(noon)
        let hidden = SkyRingCalculator.frame(for: noonState, input: noonInput,
                                             config: .standard, isExploring: false)
        #expect(!hidden.isVisible)
        #expect(hidden == .hidden)

        let (polarState, polarInput) = context(trueNoon(month: 6, day: 21), lat: 80)
        let polar = SkyRingCalculator.frame(for: polarState, input: polarInput,
                                            config: SkyRingConfig(visibility: .always, upTo: .astronomical),
                                            isExploring: false)
        #expect(polar == .hidden)
    }

    @Test func frameIsVisibleDuringTwilight() throws {
        let noon = trueNoon(month: 12, day: 14)
        let edges = try #require(eveningEdges(config: .standard))
        let instant = noon.addingTimeInterval((edges.start + 5 - 720) * 60)
        let (state, input) = context(instant)
        let frame = SkyRingCalculator.frame(for: state, input: input, config: .standard, isExploring: false)
        #expect(frame.isVisible)
        #expect(frame.opacity == 1)
        #expect(!frame.ring.arcs.isEmpty)
        let direct = SkyRingCalculator.ring(for: state, input: input, config: .standard, isExploring: false)
        #expect(frame.ring == direct)
    }
}
