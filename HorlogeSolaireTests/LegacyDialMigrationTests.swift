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

    @Test func freshInstallOnlySetsTheFlag() {
        withDefaults { d in
            LegacyDialMigration.run(d)
            #expect(d.bool(forKey: doneKey))
            #expect(d.object(forKey: PrefKey.dial) == nil)
            #expect(d.object(forKey: zeroKey) == nil)
            #expect(d.object(forKey: EnabledDials.key) == nil)
        }
    }

    @Test func displayedLegacyLatinDialBecomesLatinWithItsZero() {
        let cases: [(String, ZeroPosition)] = [
            ("latinIndexZeroBottom", .bottom), ("latinIndexZeroTop", .top),
            ("latinTwoHandsZeroBottom", .bottom), ("latinTwoHandsZeroTop", .top),
        ]
        for (legacy, expected) in cases {
            withDefaults { d in
                d.set(legacy, forKey: PrefKey.dial)
                LegacyDialMigration.run(d)
                #expect(d.string(forKey: PrefKey.dial) == DialKind.latin.rawValue, "from \(legacy)")
                #expect(zero(d) == expected.rawValue, "from \(legacy)")
            }
        }
    }

    @Test func nonLatinDialAndNothingDisabledIsLeftAlone() {
        withDefaults { d in
            d.set(DialKind.legal.rawValue, forKey: PrefKey.dial)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: PrefKey.dial) == DialKind.legal.rawValue)
            #expect(d.object(forKey: zeroKey) == nil)
        }
    }

    @Test func disabledLegacyDialGivesZeroOfFirstActiveOne() {
        withDefaults { d in
            d.set(DialKind.legal.rawValue, forKey: PrefKey.dial)
            d.set("latinIndexZeroBottom", forKey: EnabledDials.key)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: PrefKey.dial) == DialKind.legal.rawValue)
            #expect(zero(d) == ZeroPosition.top.rawValue)
            #expect(d.string(forKey: EnabledDials.key) == "latinIndexZeroBottom")
        }
    }

    @Test func latinIsDisabledOnlyWhenAllFourLegacyDialsWere() {
        withDefaults { d in
            let all = LegacyDial.latinRawValues.joined(separator: ",")
            d.set(all, forKey: EnabledDials.key)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: EnabledDials.key) == all + "," + DialKind.latin.rawValue)
            #expect(zero(d) == ZeroPosition.bottom.rawValue)
        }
        withDefaults { d in
            let three = LegacyDial.latinRawValues.dropLast().joined(separator: ",")
            d.set(three, forKey: EnabledDials.key)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: EnabledDials.key) == three)
        }
    }

    @Test func runsOnlyOnce() {
        withDefaults { d in
            LegacyDialMigration.run(d)
            d.set("latinIndexZeroTop", forKey: PrefKey.dial)
            LegacyDialMigration.run(d)
            #expect(d.string(forKey: PrefKey.dial) == "latinIndexZeroTop")
        }
    }

    @Test func unrelatedPreferencesAreKept() {
        withDefaults { d in
            d.set(true, forKey: PrefKey.blackBackground)
            d.set("astronomical", forKey: PrefKey.night)
            d.set("latinTwoHandsZeroTop", forKey: PrefKey.dial)
            LegacyDialMigration.run(d)
            #expect(d.bool(forKey: PrefKey.blackBackground))
            #expect(d.string(forKey: PrefKey.night) == "astronomical")
        }
    }
}
