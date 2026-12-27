//
//  LegacyDialMigrationTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 24.12.2026.
//


import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct LegacyDialMigrationTests {

    private let doneKey = "migration.latinDialsMerged"
    private let zeroKey = DialLook.key(PrefKey.zeroPosition, for: .latin)
    private let displayedKey = LegacyDialMigration.displayedKey
    private let disabledKey = LegacyDialMigration.disabledKey

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.LegacyDialMigration.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private func zero(_ defaults: UserDefaults) -> ZeroPosition.RawValue? {
        defaults.object(forKey: zeroKey) as? ZeroPosition.RawValue
    }

    @Test func legacyKeysKeepTheirVersionOneNames() {
        #expect(displayedKey == "clock.dial")
        #expect(disabledKey == "dials.disabled")
    }

    @Test func freshInstallOnlySetsTheFlag() {
        withDefaults { d in
            LegacyDialMigration.run(d)
            #expect(d.bool(forKey: doneKey))
            #expect(d.object(forKey: displayedKey) == nil)
            #expect(d.object(forKey: zeroKey) == nil)
            #expect(d.object(forKey: disabledKey) == nil)
        }
    }

    @Test func displayedLegacyLatinDialBecomesLatinWithItsZero() {
        let cases: [(String, ZeroPosition)] = [
            ("latinIndexZeroBottom", .bottom), ("latinIndexZeroTop", .top),
            ("latinTwoHandsZeroBottom", .bottom), ("latinTwoHandsZeroTop", .top),
        ]
        for (legacy, expected) in cases {
            withDefaults { d in
                d.set(legacy, forKey: displayedKey)
                LegacyDialMigration.run(d)
                #expect(d.string(forKey: displayedKey) == TimeType.latin.rawValue, "from \(legacy)")
                #expect(zero(d) == expected.rawValue, "from \(legacy)")
            }
        }
    }

    @Test func nonLatinDialAndNothingDisabledIsLeftAlone() {
        withDefaults { d in
            d.set(TimeType.legal.rawValue, forKey: displayedKey)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: displayedKey) == TimeType.legal.rawValue)
            #expect(d.object(forKey: zeroKey) == nil)
        }
    }

    @Test func disabledLegacyDialGivesZeroOfFirstActiveOne() {
        withDefaults { d in
            d.set(TimeType.legal.rawValue, forKey: displayedKey)
            d.set("latinIndexZeroBottom", forKey: disabledKey)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: displayedKey) == TimeType.legal.rawValue)
            #expect(zero(d) == ZeroPosition.top.rawValue)
            #expect(d.string(forKey: disabledKey) == "latinIndexZeroBottom")
        }
    }

    @Test func latinIsDisabledOnlyWhenAllFourLegacyDialsWere() {
        withDefaults { d in
            let all = LegacyDial.latinRawValues.joined(separator: ",")
            d.set(all, forKey: disabledKey)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: disabledKey) == all + "," + TimeType.latin.rawValue)
            #expect(zero(d) == ZeroPosition.bottom.rawValue)
        }
        withDefaults { d in
            let three = LegacyDial.latinRawValues.dropLast().joined(separator: ",")
            d.set(three, forKey: disabledKey)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: disabledKey) == three)
        }
    }

    @Test func runsOnlyOnce() {
        withDefaults { d in
            LegacyDialMigration.run(d)
            d.set("latinIndexZeroTop", forKey: displayedKey)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: displayedKey) == "latinIndexZeroTop")
        }
    }

    @Test func unrelatedPreferencesAreKept() {
        withDefaults { d in
            d.set(true, forKey: PrefKey.blackBackground)
            d.set("astronomical", forKey: PrefKey.night)
            d.set("latinTwoHandsZeroTop", forKey: displayedKey)
            LegacyDialMigration.run(d)
            #expect(d.bool(forKey: PrefKey.blackBackground))
            #expect(d.string(forKey: PrefKey.night) == "astronomical")
        }
    }
}
