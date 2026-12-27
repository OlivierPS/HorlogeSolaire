//
//  SkyZonesMigrationTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 26.12.2026.
//


//
//  SkyZonesMigrationTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct SkyZonesMigrationTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.SkyZonesMigration.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private func hasNewKeys(_ d: UserDefaults, for dial: TimeType) -> Bool {
        [PrefKey.ringVisibility, PrefKey.ringTransitionDuration, PrefKey.ringGolden, PrefKey.ringUpTo, PrefKey.nightStartsAt]
            .contains { d.object(forKey: DialLook.key($0, for: dial)) != nil }
    }

    @Test func freshInstallOnlySetsTheFlag() {
        withDefaults { d in
            SkyZonesMigration.run(d)
            #expect(d.bool(forKey: PrefKey.skyZonesMigrationDone))
            for dial in TimeType.allCases {
                #expect(!hasNewKeys(d, for: dial), "\(dial)")
            }
        }
    }

    @Test func globalLegacyValuesApplyToEveryDial() {
        withDefaults { d in
            d.set("always", forKey: PrefKey.ringMode)
            d.set(false, forKey: PrefKey.showGoldenHour)
            d.set("astro", forKey: PrefKey.night)
            SkyZonesMigration.run(d)
            let expected = SkyRingConfig(visibility: .always, transitionDuration: .thirtyMinutes,
                                         showsGoldenHour: false, upTo: .astronomical)
            for dial in TimeType.allCases {
                let look = DialLook.stored(for: dial, defaults: d)
                #expect(look.ring == expected, "\(dial)")
                #expect(look.nightStart == .sunriseSunset, "\(dial)")
            }
        }
    }

    @Test func dialValueWinsOverTheGlobalOne() {
        withDefaults { d in
            d.set("always", forKey: PrefKey.ringMode)
            d.set("off", forKey: DialLook.key(PrefKey.ringMode, for: .latin))
            d.set(false, forKey: DialLook.key(PrefKey.showGoldenHour, for: .latin))
            SkyZonesMigration.run(d)
            let latin = DialLook.stored(for: .latin, defaults: d)
            #expect(latin.ring.visibility == .never)
            #expect(!latin.ring.showsGoldenHour)
            let legal = DialLook.stored(for: .legal, defaults: d)
            #expect(legal.ring.visibility == .always)
            #expect(legal.ring.showsGoldenHour)
        }
    }

    @Test func onlyDialsWithStoredValuesGetKeys() {
        withDefaults { d in
            d.set("off", forKey: DialLook.key(PrefKey.ringMode, for: .latin))
            SkyZonesMigration.run(d)
            #expect(hasNewKeys(d, for: .latin))
            for dial in [TimeType.trueSolar, .meanSolar, .legal] {
                #expect(!hasNewKeys(d, for: dial), "\(dial)")
                #expect(DialLook.stored(for: dial, defaults: d).ring == SkyRingConfig.standard)
            }
        }
    }

    @Test func oldNightAloneBecomesUpTo() {
        withDefaults { d in
            d.set("nautical", forKey: PrefKey.night)
            SkyZonesMigration.run(d)
            let look = DialLook.stored(for: .trueSolar, defaults: d)
            #expect(look.ring == SkyRingConfig(upTo: .nautical))
            #expect(look.nightStart == .sunriseSunset)
        }
    }

    @Test func runsOnlyOnce() {
        withDefaults { d in
            SkyZonesMigration.run(d)
            d.set("always", forKey: PrefKey.ringMode)
            SkyZonesMigration.run(d)
            for dial in TimeType.allCases {
                #expect(!hasNewKeys(d, for: dial), "\(dial)")
            }
        }
    }

    @Test func legacyKeysAreKept() {
        withDefaults { d in
            d.set("always", forKey: PrefKey.ringMode)
            d.set(false, forKey: PrefKey.showGoldenHour)
            d.set("astro", forKey: PrefKey.night)
            SkyZonesMigration.run(d)
            #expect(d.string(forKey: PrefKey.ringMode) == "always")
            #expect(d.object(forKey: PrefKey.showGoldenHour) as? Bool == false)
            #expect(d.string(forKey: PrefKey.night) == "astro")
        }
    }
}
