//
//  SkyRingConfigRingTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRingConfigRingTests {
    static let london = TimeZone(identifier: "Europe/London")!
    static let madrid = TimeZone(identifier: "Europe/Madrid")!
    static let zurich = TimeZone(identifier: "Europe/Zurich")!
    static let lat = 51.47722

    // MARK: - Aides

    private func trueNoon(month: Int, day: Int) -> Date {
        let noon = UTCDate.noon(year: 2026, month: month, day: day)
        let eot = SunEphemeris.position(at: noon).eotMinutes
        return noon.addingTimeInterval(-60 * eot)
    }

    private func halfDaySeconds(lat: Double, noon: Date) -> TimeInterval {
        let decl = SunEphemeris.position(at: noon).declRad
        let h0 = SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: lat, declRad: decl)
        return 4 * h0 * 60
    }

    private func make(_ instant: Date, timeType: TimeType = .trueSolar, layout: DialLayout = DialLayout(),
                      lat: Double = SkyRingConfigRingTests.lat, lon: Double = 0,
                      timeZone: TimeZone = SkyRingConfigRingTests.london,
                      config: SkyRingConfig, fixed: Bool = false) -> (ClockState, SkyRing) {
        let input = ClockInput(instant: instant, longitudeDeg: lon, latitudeDeg: lat,
                               timeZone: timeZone, timeType: timeType, layout: layout)
        let state = ClockCalculator.state(for: input)
        return (state, SkyRingCalculator.ring(for: state, input: input, config: config, isExploring: fixed))
    }

    private func makeStyle(_ instant: Date, lat: Double, style: DialStyle,
                           config: SkyRingConfig) -> (ClockState, SkyRing) {
        let input = ClockInput(instant: instant, longitudeDeg: 0, latitudeDeg: lat,
                               timeZone: Self.london, style: style, cycleHours: .twentyFour)
        let state = ClockCalculator.state(for: input)
        return (state, SkyRingCalculator.ring(for: state, input: input, config: config, isExploring: false))
    }

    /// Zone attendue à une heure solaire vraie, calculée sans passer par `SkyZones`.
    private func expectedZone(trueMin: Double, lat: Double, decl: Double, config: SkyRingConfig) -> SkyZone? {
        let alt = SolarGeometry.altitudeDeg(trueMin: trueMin, latDeg: lat, declRad: decl)
        let zone: SkyZone
        if alt < -18 {
            zone = .night
        } else if alt < -12 {
            zone = .astro
        } else if alt < -6 {
            zone = .naut
        } else if alt < SolarConstants.horizonDeg {
            zone = .civil
        } else if alt < SolarConstants.goldenMaxDeg {
            zone = .gold
        } else {
            zone = .day
        }
        return config.shows(zone) ? zone : nil
    }

    private func isEmpty(_ ring: SkyRing) -> Bool {
        ring.zones.allSatisfy { $0 == nil }
    }

    private static let everything = SkyRingConfig(visibility: .always, showsGoldenHour: true, upTo: .astronomical)

    // MARK: - Modes

    @Test func neverHidesTheRingOnlyInRealTime() {
        let noon = trueNoon(month: 12, day: 14)
        let config = SkyRingConfig(visibility: .never, upTo: .astronomical)
        #expect(isEmpty(make(noon, config: config).1))
        #expect(!isEmpty(make(noon, config: config, fixed: true).1), "exploration : comme Always")
    }

    @Test func explorationForcesAlways() {
        let noon = trueNoon(month: 12, day: 14)
        let near = SkyRingConfig(visibility: .nearTwilight, upTo: .astronomical)
        #expect(isEmpty(make(noon, config: near).1), "midi, hors fenêtre")
        #expect(!isEmpty(make(noon, config: near, fixed: true).1))
    }

    @Test func alwaysDrawsSomethingAtTwilightLatitudes() {
        let noon = trueNoon(month: 12, day: 14)
        #expect(!isEmpty(make(noon, config: Self.everything).1))
        #expect(!isEmpty(make(noon, layout: DialLayout(cycleHours: .twentyFour),
                              config: Self.everything).1))
    }

    @Test func noLatitudeGivesAnEmptyRing() {
        let input = ClockInput(instant: trueNoon(month: 12, day: 14), longitudeDeg: 0, latitudeDeg: nil,
                               timeZone: Self.london, timeType: .trueSolar, layout: DialLayout())
        let state = ClockCalculator.state(for: input)
        let ring = SkyRingCalculator.ring(for: state, input: input, config: Self.everything, isExploring: false)
        #expect(isEmpty(ring))
    }

    // MARK: - Cadran de 12 h : demi-tour affiché

    @Test func twelveHourAlwaysShowsTheDisplayedHalf() {
        let noon = trueNoon(month: 12, day: 14)
        for offsetHours in [-4.0, 8.0] {
            let instant = noon.addingTimeInterval(offsetHours * 3600)
            let (state, ring) = make(instant, config: Self.everything)
            #expect(state.originDeg == 0)
            let base = state.shownSeconds / 60 < 720 ? 0.0 : 720.0
            var mismatches: [Int] = []
            for k in 0..<360 {
                let expected = expectedZone(trueMin: base + 2 * Double(k) + 1, lat: Self.lat,
                                            decl: state.declRad, config: Self.everything)
                if ring.zones[k] != expected { mismatches.append(k) }
            }
            #expect(mismatches.isEmpty, "décalage \(offsetHours) h, écarts : \(mismatches.prefix(5))")
        }
    }

    @Test func legalDialShowsTheDisplayedHalfNotTheSolarOne() {
        // Cadix en été : l’heure légale avance d’environ 2 h 30 sur l’heure solaire.
        // À 14:00 légales (environ 11:30 solaires), le cadran affiche le demi-tour du soir.
        let cadiz = (lat: 36.5271, lon: -6.2886)
        let afternoon = civilToInstant(year: 2026, month: 6, day: 21, hour: 14, minute: 0,
                                       timeZone: Self.madrid)
        let pm = make(afternoon, timeType: .legal, lat: cadiz.lat, lon: cadiz.lon,
                      timeZone: Self.madrid, config: Self.everything)
        #expect(pm.0.originDeg == 0)
        #expect(pm.1.zones[300] != nil, "22:00 légales : après le coucher")
        #expect(pm.1.zones[210] == nil, "19:00 légales : plein jour (le lever n’est pas montré ici)")

        let morning = civilToInstant(year: 2026, month: 6, day: 21, hour: 10, minute: 0,
                                     timeZone: Self.madrid)
        let am = make(morning, timeType: .legal, lat: cadiz.lat, lon: cadiz.lon,
                      timeZone: Self.madrid, config: Self.everything)
        #expect(am.1.zones[210] != nil, "07:00 légales : autour du lever")
        #expect(am.1.zones[300] == nil, "10:00 légales : plein jour")
    }

    @Test func duskTailContinuesAfterMidnightOnTheLegalDial() {
        // Lausanne en été : le crépuscule astronomique finit vers 00:15 légales. Après minuit,
        // le demi-tour du matin montre la fin de la zone du soir ; l’aube n’est pas encore active.
        let near = SkyRingConfig(visibility: .nearTwilight, upTo: .astronomical)
        let lausanne = (lat: 46.5197, lon: 6.6327)

        let before = civilToInstant(year: 2026, month: 6, day: 21, hour: 23, minute: 50,
                                    timeZone: Self.zurich)
        let beforeRing = make(before, timeType: .legal, lat: lausanne.lat, lon: lausanne.lon,
                              timeZone: Self.zurich, config: near).1
        #expect(beforeRing.zones[355] != nil, "23:50 : le crépuscule est en cours")

        let after = civilToInstant(year: 2026, month: 6, day: 22, hour: 0, minute: 10,
                                   timeZone: Self.zurich)
        let afterRing = make(after, timeType: .legal, lat: lausanne.lat, lon: lausanne.lon,
                             timeZone: Self.zurich, config: near).1
        #expect(afterRing.zones[1] != nil, "00:03 : la fin du crépuscule du soir")
        #expect(afterRing.zones[85] == nil, "02:50 : l’aube n’est pas la zone active")
    }

    // MARK: - Cadran de 24 h et mode « Near twilight »

    @Test func nearTwentyFourHourShowsOnlyTheActiveTransition() {
        let noon = trueNoon(month: 12, day: 14)
        let half = halfDaySeconds(lat: Self.lat, noon: noon)
        let sunsetMin = 720 + half / 60
        let sunriseMin = 720 - half / 60
        let layout = DialLayout(cycleHours: .twentyFour)
        let standard = SkyRingConfig.standard

        let beforeSunset = noon.addingTimeInterval(half - 600)
        let ring = make(beforeSunset, layout: layout, config: standard).1
        let eveningSlot = (Int((sunsetMin + 10) / 4) + 180) % 360
        let morningSlot = (Int((sunriseMin - 20) / 4) + 180) % 360
        #expect(ring.zones[eveningSlot] != nil, "le crépuscule du soir est affiché")
        #expect(ring.zones[morningSlot] == nil, "l’aube est invisible")

        let beforeSunrise = noon.addingTimeInterval(-half - 600)
        let dawn = make(beforeSunrise, layout: layout, config: standard).1
        #expect(dawn.zones[morningSlot] != nil, "l’aube est affichée")
        #expect(dawn.zones[eveningSlot] == nil, "le crépuscule est invisible")
    }

    @Test func nearTwelveHourShowsTheSideOfTheDisplayedHalf() {
        let noon = trueNoon(month: 12, day: 14)
        let half = halfDaySeconds(lat: Self.lat, noon: noon)
        let sunsetMin = 720 + half / 60
        let sunriseMin = 720 - half / 60

        let evening = make(noon.addingTimeInterval(half - 600), config: .standard).1
        #expect(evening.zones[Int((sunsetMin + 10 - 720) / 2)] != nil)

        let morning = make(noon.addingTimeInterval(-half - 600), config: .standard).1
        #expect(morning.zones[Int((sunriseMin - 20) / 2)] != nil)
    }

    @Test func nearIsEmptyFarFromTwilight() {
        let noon = trueNoon(month: 12, day: 14)
        #expect(isEmpty(make(noon, config: .standard).1))
        #expect(isEmpty(make(noon, layout: DialLayout(cycleHours: .twentyFour), config: .standard).1))
    }

    // MARK: - Zéro « Switching » (latin de 12 h)

    private var switching: DialLayout { DialLayout(zeroPosition: .switching) }

    @Test func switchingShowsOnlyGoldenHoursByDay() {
        let noon = trueNoon(month: 12, day: 14)
        let day = make(noon.addingTimeInterval(1800), timeType: .latin, layout: switching,
                       config: Self.everything).1.zones.compactMap { $0 }
        #expect(!day.isEmpty)
        #expect(day.allSatisfy { $0 == .gold })

        let noGold = SkyRingConfig(visibility: .always, showsGoldenHour: false, upTo: .astronomical)
        let none = make(noon.addingTimeInterval(1800), timeType: .latin, layout: switching, config: noGold).1
        #expect(isEmpty(none), "le jour, sans heure dorée : rien")
    }

    @Test func switchingShowsOnlyTwilightsByNight() {
        let noon = trueNoon(month: 12, day: 14)
        let night = make(noon.addingTimeInterval(12 * 3600 + 1800), timeType: .latin, layout: switching,
                         config: Self.everything).1.zones.compactMap { $0 }
        #expect(!night.isEmpty)
        #expect(night.allSatisfy { [SkyZone.civil, .naut, .astro].contains($0) })
    }

    @Test func switchingNearFiltersTheActiveTransitionBySunPhase() {
        let noon = trueNoon(month: 12, day: 14)
        let half = halfDaySeconds(lat: Self.lat, noon: noon)
        let near = SkyRingConfig(visibility: .nearTwilight, upTo: .astronomical)

        let beforeSunset = make(noon.addingTimeInterval(half - 600), timeType: .latin, layout: switching,
                                config: near).1.zones.compactMap { $0 }
        #expect(!beforeSunset.isEmpty)
        #expect(beforeSunset.allSatisfy { $0 == .gold }, "Soleil levé : heure dorée seule")

        let afterSunset = make(noon.addingTimeInterval(half + 600), timeType: .latin, layout: switching,
                               config: near).1.zones.compactMap { $0 }
        #expect(!afterSunset.isEmpty)
        #expect(afterSunset.allSatisfy { [SkyZone.civil, .naut, .astro].contains($0) },
                "Soleil couché : crépuscules seuls")
    }

    // MARK: - Latitudes polaires

    @Test func polarFallbackRingEqualsSolarRing() {
        let noon = trueNoon(month: 12, day: 14)
        let latin = makeStyle(noon, lat: 80, style: .latinIndex, config: Self.everything)
        let solar = makeStyle(noon, lat: 80, style: .solar, config: Self.everything)
        #expect(latin.0.effectiveStyle == .solar)
        #expect(latin.1 == solar.1)
    }

    @Test func polarDayHasNoRing() {
        let noon = trueNoon(month: 6, day: 21)
        #expect(isEmpty(make(noon, lat: 80, config: Self.everything).1), "toujours Always, mais rien à montrer")
        #expect(isEmpty(make(noon, layout: DialLayout(cycleHours: .twentyFour), lat: 80,
                             config: Self.everything).1))
    }

    @Test func polarNightShowsTheTwilightsAroundNoonOnly() {
        let noon = trueNoon(month: 12, day: 21)
        let near = SkyRingConfig(visibility: .nearTwilight, upTo: .astronomical)
        #expect(!isEmpty(make(noon.addingTimeInterval(300), lat: 80, config: near).1),
                "midi : zone de transition active")
        #expect(isEmpty(make(noon.addingTimeInterval(12 * 3600), lat: 80, config: near).1),
                "minuit : loin de la zone")
        let always = make(noon.addingTimeInterval(300), lat: 80, config: Self.everything).1
        #expect(always.zones.compactMap { $0 }.allSatisfy { [SkyZone.civil, .naut, .astro].contains($0) })
    }
}
