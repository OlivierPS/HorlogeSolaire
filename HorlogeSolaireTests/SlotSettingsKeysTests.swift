//
//  SlotSettingsKeysTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct SlotSettingsKeysTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.SlotSettingsKeys.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    /// Une valeur non standard pour chaque base de l’inventaire.
    private let sample = SlotSettingsSnapshot(values: [
        PrefKey.handStyle: .string("breguet"),
        PrefKey.dialBackground: .string("dark"),
        PrefKey.dayNight: .string("background"),
        PrefKey.cycleHours: .int(24),
        PrefKey.zeroPosition: .string("top"),
        PrefKey.twoHands: .bool(true),
        PrefKey.ringVisibility: .string("always"),
        PrefKey.ringTransitionDuration: .int(60),
        PrefKey.ringGolden: .bool(false),
        PrefKey.ringUpTo: .string("astronomical"),
        PrefKey.nightStartsAt: .string("nautical"),
        DialDisplay.keyBase: .int(DialDisplay([.readout, .place]).rawValue)
    ])

    // MARK: - Inventaire

    @Test func basesAreUniqueAndFollowTheKeySchema() {
        let bases = SlotSettingsKeys.bases
        #expect(bases.count == 12)
        #expect(Set(bases).count == bases.count)
        #expect(SlotSettingsKeys.key(PrefKey.ringVisibility, suffix: "slot03") == "ring.mode.slot03")
        #expect(SlotSettingsKeys.key(DialDisplay.keyBase, suffix: "slot01") == "display.options.slot01")
    }

    @Test func sampleCoversEveryBaseOfTheInventory() {
        #expect(Set(sample.values.keys) == Set(SlotSettingsKeys.bases))
    }

    /// Garde-fou : un champ ajouté à `DialLook` doit entrer dans l’inventaire (et dans `sample`).
    @Test func lookHasExactlyTheFieldsTheInventoryKnows() {
        withDefaults { d in
            let look = DialLook.stored(for: ClockSlot(id: "slot03", timeType: .latin), defaults: d)
            // handStyle, dialBackground, dayNight, cycleHours, zeroPosition, twoHands, ring, nightStart.
            #expect(Mirror(reflecting: look).children.count == 8)
        }
    }

    // MARK: - Instantanés

    @Test func snapshotReadsOnlyWhatIsStored() {
        withDefaults { d in
            d.set(24, forKey: SlotSettingsKeys.key(PrefKey.cycleHours, suffix: "slot01"))
            d.set("breguet", forKey: SlotSettingsKeys.key(PrefKey.handStyle, suffix: "slot01"))
            d.set("always", forKey: SlotSettingsKeys.key(PrefKey.ringVisibility, suffix: "slot02"))
            let snapshot = SlotSettingsKeys.snapshot(suffix: "slot01", defaults: d)
            #expect(snapshot.values == [PrefKey.cycleHours: .int(24), PrefKey.handStyle: .string("breguet")])
            #expect(SlotSettingsKeys.snapshot(suffix: "slot09", defaults: d).values.isEmpty)
        }
    }

    @Test func valuesOfTheWrongTypeAreIgnored() {
        withDefaults { d in
            d.set("twenty-four", forKey: SlotSettingsKeys.key(PrefKey.cycleHours, suffix: "slot01"))
            d.set(5, forKey: SlotSettingsKeys.key(PrefKey.handStyle, suffix: "slot01"))
            #expect(SlotSettingsKeys.snapshot(suffix: "slot01", defaults: d).values.isEmpty)
        }
    }

    @Test func applyWritesTheValuesAndClearsTheOthers() {
        withDefaults { d in
            d.set("always", forKey: SlotSettingsKeys.key(PrefKey.ringVisibility, suffix: "slot02"))
            d.set(true, forKey: SlotSettingsKeys.key(PrefKey.twoHands, suffix: "slot02"))
            let snapshot = SlotSettingsSnapshot(values: [PrefKey.cycleHours: .int(24)])
            SlotSettingsKeys.apply(snapshot, suffix: "slot02", defaults: d)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot02", defaults: d) == snapshot)
            #expect(d.object(forKey: SlotSettingsKeys.key(PrefKey.ringVisibility, suffix: "slot02")) == nil)
            #expect(d.object(forKey: SlotSettingsKeys.key(PrefKey.twoHands, suffix: "slot02")) == nil)
        }
    }

    // MARK: - Copie et suppression

    @Test func copyDuplicatesEverythingAndLeavesTheSourceIntact() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot01", defaults: d)
            SlotSettingsKeys.copy(from: "slot01", to: "slot05", defaults: d)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot05", defaults: d) == sample)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot01", defaults: d) == sample)
        }
    }

    @Test func copiedSlotsAreIndependent() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot01", defaults: d)
            SlotSettingsKeys.copy(from: "slot01", to: "slot05", defaults: d)
            d.set(12, forKey: SlotSettingsKeys.key(PrefKey.cycleHours, suffix: "slot05"))
            #expect(SlotSettingsKeys.snapshot(suffix: "slot01", defaults: d).values[PrefKey.cycleHours] == .int(24))
        }
    }

    @Test func copyOfAnUnconfiguredSlotLeavesTheCopyUnconfigured() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot05", defaults: d)
            SlotSettingsKeys.copy(from: "slot01", to: "slot05", defaults: d)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot05", defaults: d).values.isEmpty)
        }
    }

    @Test func removeClearsEverySettingOfTheSlotOnly() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot01", defaults: d)
            SlotSettingsKeys.apply(sample, suffix: "slot02", defaults: d)
            d.set("legacy", forKey: PrefKey.handStyle)
            SlotSettingsKeys.remove(suffix: "slot01", defaults: d)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot01", defaults: d).values.isEmpty)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot02", defaults: d) == sample)
            #expect(d.string(forKey: PrefKey.handStyle) == "legacy", "les clés globales restent")
        }
    }
}
