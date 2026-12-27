//
//  LegacySkySettingsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Testing
@testable import SolarCore

@Suite struct LegacySkySettingsTests {
    private func migrate(dial: LegacySkyValues = LegacySkyValues(),
                         global: LegacySkyValues = LegacySkyValues()) -> MigratedSkySettings {
        LegacySkySettings.migrate(dial: dial, global: global)
    }

    @Test func noStoredValueGivesTheOldDefaults() {
        let result = migrate()
        #expect(result.ring == SkyRingConfig.standard)
        #expect(result.nightStart == .sunriseSunset)
    }

    @Test func ringModeMapping() {
        let cases: [(String, RingVisibility)] = [
            ("off", .never), ("near", .nearTwilight), ("always", .always)
        ]
        for (raw, expected) in cases {
            #expect(migrate(global: LegacySkyValues(ringMode: raw)).ring.visibility == expected, "\(raw)")
        }
    }

    @Test func oldNightBecomesUpTo() {
        let cases: [(String, TwilightLimit)] = [
            ("civil", .civil), ("nautical", .nautical), ("astro", .astronomical)
        ]
        for (raw, expected) in cases {
            let result = migrate(global: LegacySkyValues(night: raw))
            #expect(result.ring.upTo == expected, "\(raw)")
            #expect(result.nightStart == .sunriseSunset, "l’indicateur ne change pas")
        }
    }

    @Test func goldenHourIsKept() {
        #expect(!migrate(global: LegacySkyValues(showGoldenHour: false)).ring.showsGoldenHour)
        #expect(migrate(global: LegacySkyValues(showGoldenHour: true)).ring.showsGoldenHour)
    }

    @Test func fadeIsThirtyMinutes() {
        #expect(migrate().ring.transitionDuration == .thirtyMinutes)
    }

    @Test func dialValueWinsOverTheGlobalOne() {
        let result = migrate(
            dial: LegacySkyValues(ringMode: "always", showGoldenHour: false),
            global: LegacySkyValues(ringMode: "off", showGoldenHour: true, night: "nautical"))
        #expect(result.ring == SkyRingConfig(visibility: .always, transitionDuration: .thirtyMinutes,
                                             showsGoldenHour: false, upTo: .nautical))
    }

    @Test func invalidDialValueFallsBackToTheGlobalOne() {
        let result = migrate(
            dial: LegacySkyValues(ringMode: "sometimes", night: "dusk"),
            global: LegacySkyValues(ringMode: "off", night: "astro"))
        #expect(result.ring.visibility == .never)
        #expect(result.ring.upTo == .astronomical)
    }

    @Test func invalidGlobalValueFallsBackToTheDefault() {
        let result = migrate(global: LegacySkyValues(ringMode: "x", night: "y"))
        #expect(result.ring.visibility == .nearTwilight)
        #expect(result.ring.upTo == .civil)
    }

    @Test func fullLegacyScenario() {
        // Réglages d’un utilisateur : nuit astronomique, anneau toujours affiché, sans heure dorée.
        let result = migrate(global: LegacySkyValues(ringMode: "always", showGoldenHour: false, night: "astro"))
        #expect(result.ring == SkyRingConfig(visibility: .always, transitionDuration: .thirtyMinutes,
                                             showsGoldenHour: false, upTo: .astronomical))
        #expect(result.nightStart == .sunriseSunset)
    }
}
