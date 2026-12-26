//
//  SkyTransitionsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyTransitionsTests {
    /// Équateur, subtropical, Lausanne, tempéré nordique, cercle polaire arctique, haut Arctique.
    static let latitudes = [0.0, 35.0, 46.5, 60.0, 69.0, 80.0]

    static let configs: [SkyRingConfig] = [
        SkyRingConfig(upTo: .civil),
        SkyRingConfig(upTo: .astronomical),
        SkyRingConfig(showsGoldenHour: false, upTo: .nautical),
        SkyRingConfig(upTo: .noTwilight)
    ]

    private func declRad(month: Int, day: Int) -> Double {
        SunEphemeris.position(at: UTCDate.noon(year: 2026, month: month, day: day)).declRad
    }

    /// Les zones de transition coïncident avec une recherche brute sur l’altitude du Soleil,
    /// minute par minute, sur trois jours, aux deux solstices. Les instants à moins de 0,02°
    /// d’une limite sont ignorés : l’égalité exacte n’a pas de sens numérique.
    @Test(arguments: SkyTransitionsTests.latitudes)
    func matchesBruteForceAtSolstices(lat: Double) {
        for (month, day) in [(6, 21), (12, 21)] {
            let decl = declRad(month: month, day: day)
            for config in Self.configs {
                let transitions = SkyTransitions.transitions(latDeg: lat, declRad: decl, config: config)
                guard let band = config.altitudeBand else {
                    #expect(transitions.isEmpty)
                    continue
                }
                var mismatches: [Double] = []
                var t = -1440.0
                while t <= 2880 {
                    let alt = SolarGeometry.altitudeDeg(trueMin: t, latDeg: lat, declRad: decl)
                    if abs(alt - band.low) > 0.02, abs(alt - band.high) > 0.02 {
                        let expected = alt >= band.low && alt < band.high
                        let actual = transitions.contains { $0.contains(t) }
                        if actual != expected { mismatches.append(t) }
                    }
                    t += 1
                }
                #expect(mismatches.isEmpty,
                        "lat \(lat), \(month)/\(day), \(config.upTo), écarts : \(mismatches.prefix(5))")
            }
        }
    }

    @Test func regularLatitudeHasTwoTransitionsPerDay() {
        let decl = declRad(month: 6, day: 21)
        let transitions = SkyTransitions.transitions(latDeg: 46.5, declRad: decl, config: .standard)
        #expect(transitions.count == 6, "trois jours, un lever et un coucher chacun")
        #expect(!SkyTransitions.contains(transitions, timeOfDay: 720), "midi : jour")
        #expect(transitions.allSatisfy { $0.end > $0.start })
        for (previous, next) in zip(transitions, transitions.dropFirst()) {
            #expect(previous.end < next.start, "intervalles disjoints et triés")
        }
    }

    @Test func eveningTransitionStartsWithGoldenHourAndEndsWithCivilTwilight() {
        let decl = declRad(month: 12, day: 21)
        let lat = 46.5
        let transitions = SkyTransitions.transitions(latDeg: lat, declRad: decl, config: .standard)
        let evening = transitions.first { $0.start > 720 && $0.end < 1440 }
        #expect(evening != nil)
        guard let evening else { return }
        let startAlt = SolarGeometry.altitudeDeg(trueMin: evening.start, latDeg: lat, declRad: decl)
        let endAlt = SolarGeometry.altitudeDeg(trueMin: evening.end, latDeg: lat, declRad: decl)
        #expect(abs(startAlt - SolarConstants.goldenMaxDeg) < 0.01)
        #expect(abs(endAlt - -6) < 0.01)
    }

    @Test func withoutGoldenHourTheTransitionStartsAtSunset() {
        let decl = declRad(month: 12, day: 21)
        let lat = 46.5
        let config = SkyRingConfig(showsGoldenHour: false, upTo: .civil)
        let transitions = SkyTransitions.transitions(latDeg: lat, declRad: decl, config: config)
        let evening = transitions.first { $0.start > 720 && $0.end < 1440 }
        #expect(evening != nil)
        guard let evening else { return }
        let startAlt = SolarGeometry.altitudeDeg(trueMin: evening.start, latDeg: lat, declRad: decl)
        #expect(abs(startAlt - SolarConstants.horizonDeg) < 0.01)
    }

    @Test func polarDayWithoutBandGivesNothing() {
        // À 80° N au solstice de juin, le Soleil reste au-dessus de 13° toute la journée.
        let decl = declRad(month: 6, day: 21)
        for config in Self.configs {
            #expect(SkyTransitions.transitions(latDeg: 80, declRad: decl, config: config).isEmpty)
        }
    }

    @Test func polarNightGivesOneTransitionCenteredOnNoon() {
        // À 80° N au solstice de décembre, le Soleil culmine à −13° : seuls le nautique et
        // l’astronomique existent, autour de midi.
        let decl = declRad(month: 12, day: 21)
        let config = SkyRingConfig(upTo: .astronomical)
        let transitions = SkyTransitions.transitions(latDeg: 80, declRad: decl, config: config)
        #expect(transitions.count == 3, "un par jour, jamais de lever ni de coucher")
        let today = transitions.first { $0.contains(720) }
        #expect(today != nil)
        guard let today else { return }
        #expect(abs((today.start + today.end) / 2 - 720) < 1e-6)
        #expect(today.end - today.start > 60)
        #expect(!SkyTransitions.contains(transitions, timeOfDay: 0), "minuit : trop sombre")

        let civilOnly = SkyTransitions.transitions(latDeg: 80, declRad: decl, config: SkyRingConfig(upTo: .civil))
        #expect(civilOnly.isEmpty, "midi à −13° : le civil n’est jamais atteint")
    }

    @Test func midnightSunMergesAcrossMidnight() {
        // À 69° N en juin, le Soleil reste entre −6° et +6° autour de minuit : une seule zone,
        // continue de part et d’autre de chaque minuit, séparée de la suivante par le plein jour.
        // Les deux intervalles des bords de la fenêtre (−1 et +1 jour) sont des moitiés de zone.
        let decl = declRad(month: 6, day: 21)
        let transitions = SkyTransitions.transitions(latDeg: 69, declRad: decl, config: .standard)
        #expect(transitions.contains { $0.contains(-30) && $0.contains(30) }, "minuit du jour")
        #expect(transitions.contains { $0.contains(1410) && $0.contains(1470) }, "minuit suivant")
        #expect(!transitions.contains { $0.contains(0) && $0.contains(1440) }, "séparés par le jour")
        #expect(SkyTransitions.contains(transitions, timeOfDay: 0))
        #expect(!SkyTransitions.contains(transitions, timeOfDay: 720), "midi : jour")
        #expect(transitions.count == 4, "deux zones complètes autour des minuits, plus deux moitiés aux bords de la fenêtre")
    }

    @Test func emptyBandGivesNothing() {
        let decl = declRad(month: 3, day: 20)
        let config = SkyRingConfig(showsGoldenHour: false, upTo: .noTwilight)
        #expect(SkyTransitions.transitions(latDeg: 46.5, declRad: decl, config: config).isEmpty)
    }

    @Test func timeOfDayLookupIsPeriodic() {
        let transitions = [SkyTransition(start: 1300, end: 1500)]
        #expect(SkyTransitions.contains(transitions, timeOfDay: 1400))
        #expect(SkyTransitions.contains(transitions, timeOfDay: 20), "1460 modulo 1440")
        #expect(SkyTransitions.contains(transitions, timeOfDay: -100), "1340 modulo 1440")
        #expect(!SkyTransitions.contains(transitions, timeOfDay: 100))
        #expect(!SkyTransitions.contains(transitions, timeOfDay: 700))
    }

    @Test func marginExtendsTheWindowOnBothSides() {
        let transition = SkyTransition(start: 1000, end: 1100)
        #expect(!transition.contains(980))
        #expect(transition.contains(980, margin: 30))
        #expect(transition.contains(1130, margin: 30))
        #expect(!transition.contains(1131, margin: 30))
    }
}
