//
//  SlotsMigrationTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct SlotsMigrationTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.SlotsMigration.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private func snapshot(_ d: UserDefaults, _ id: String) -> SlotSettingsSnapshot {
        SlotSettingsKeys.snapshot(suffix: id, defaults: d)
    }

    // MARK: - Installation neuve

    @Test func freshInstallGetsTheFourSlotsAndNoSettings() {
        withDefaults { d in
            SlotsMigration.run(d)
            let list = ClockSlotStorage.loadList(d)
            #expect(list == ClockSlotList.initial())
            #expect(d.string(forKey: ClockSlotStorage.currentKey) == "slot01")
            #expect(d.bool(forKey: SlotsMigration.doneKey))
            for id in ["slot01", "slot02", "slot03", "slot04"] {
                #expect(snapshot(d, id).values.isEmpty, "\(id)")
            }
        }
    }

    // MARK: - dials.disabled et clock.dial

    @Test func disabledTypesAndTheDisplayedOneAreCarriedOver() {
        withDefaults { d in
            d.set("latin,legal", forKey: SlotsMigration.legacyDisabledKey)
            d.set("meanSolar", forKey: SlotsMigration.legacyDialKey)
            SlotsMigration.run(d)
            let list = ClockSlotStorage.loadList(d)
            let active = (list?.activeSlots ?? []).map { $0.timeType }
            #expect(active == [.trueSolar, .meanSolar])
            #expect(d.string(forKey: ClockSlotStorage.currentKey) == "slot02")
        }
    }

    @Test func aDisplayedTypeThatWasDisabledMovesToTheNextActiveSlot() {
        withDefaults { d in
            d.set("latin", forKey: SlotsMigration.legacyDisabledKey)
            d.set("latin", forKey: SlotsMigration.legacyDialKey)
            SlotsMigration.run(d)
            #expect(d.string(forKey: ClockSlotStorage.currentKey) == "slot04")
        }
    }

    // MARK: - Réglages

    @Test func theSettingsOfEachTimeTypeFollowItsSlot() {
        withDefaults { d in
            d.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: .latin))
            d.set("breguet", forKey: PrefKey.handStyle)
            d.set(5, forKey: DialDisplay.key(for: .legal))
            SlotsMigration.run(d)
            let latin = snapshot(d, "slot03")
            #expect(latin.values == [PrefKey.cycleHours: .int(24), PrefKey.handStyle: .string("breguet")])
            let trueSolar = snapshot(d, "slot01")
            #expect(trueSolar.values == [PrefKey.handStyle: .string("breguet")])
            let legal = snapshot(d, "slot04")
            #expect(legal.values == [PrefKey.handStyle: .string("breguet"), DialDisplay.keyBase: .int(5)])
        }
    }

    @Test func legacyGlobalDisplayKeysBecomeExplicitOptionsOfEverySlot() {
        withDefaults { d in
            d.set(true, forKey: DisplayKey.showReadout)
            SlotsMigration.run(d)
            let expected: DialDisplay = [.readout, .secondHand]
            for id in ["slot01", "slot02", "slot03", "slot04"] {
                #expect(snapshot(d, id).values[DialDisplay.keyBase] == .int(expected.rawValue), "\(id)")
            }
        }
    }

    // MARK: - Réversibilité et relance

    @Test func legacyKeysAreKept() {
        withDefaults { d in
            d.set("latin,legal", forKey: SlotsMigration.legacyDisabledKey)
            d.set("meanSolar", forKey: SlotsMigration.legacyDialKey)
            d.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: .latin))
            d.set("breguet", forKey: PrefKey.handStyle)
            SlotsMigration.run(d)
            #expect(d.string(forKey: SlotsMigration.legacyDisabledKey) == "latin,legal")
            #expect(d.string(forKey: SlotsMigration.legacyDialKey) == "meanSolar")
            #expect(d.integer(forKey: DialLook.key(PrefKey.cycleHours, for: .latin)) == 24)
            #expect(d.string(forKey: PrefKey.handStyle) == "breguet")
        }
    }

    @Test func runsOnlyOnce() {
        withDefaults { d in
            d.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: .latin))
            SlotsMigration.run(d)
            d.set(12, forKey: SlotSettingsKeys.key(PrefKey.cycleHours, suffix: "slot03"))
            d.set(6, forKey: DialLook.key(PrefKey.cycleHours, for: .latin))
            d.set("legal", forKey: SlotsMigration.legacyDisabledKey)
            SlotsMigration.run(d)
            #expect(d.integer(forKey: SlotSettingsKeys.key(PrefKey.cycleHours, suffix: "slot03")) == 12)
            let list = ClockSlotStorage.loadList(d)
            #expect(list == ClockSlotList.initial())
        }
    }

    @Test func anExistingListWinsAndNothingIsCopied() {
        withDefaults { d in
            var custom = ClockSlotList.initial()
            let added = custom.add(timeType: .latin, name: "Nuit")
            #expect(added != nil)
            ClockSlotStorage.save(custom, currentID: "slot05", in: d)
            d.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: .latin))
            SlotsMigration.run(d)
            let list = ClockSlotStorage.loadList(d)
            #expect(list == custom)
            #expect(d.string(forKey: ClockSlotStorage.currentKey) == "slot05")
            #expect(snapshot(d, "slot03").values.isEmpty)
            #expect(d.bool(forKey: SlotsMigration.doneKey))
        }
    }

    // MARK: - Avec le magasin

    @Test func theStoreLoadsWhatTheMigrationWrote() {
        withDefaults { d in
            d.set("legal", forKey: SlotsMigration.legacyDisabledKey)
            d.set("latin", forKey: SlotsMigration.legacyDialKey)
            SlotsMigration.run(d)
            let store = ClockSlotStore(defaults: d)
            #expect(store.currentSlot.timeType == .latin)
            #expect(store.activeCount == 3)
            let stored = ClockSlotStorage.loadList(d)
            let inMemory = store.list
            #expect(stored == inMemory)
        }
    }
}
