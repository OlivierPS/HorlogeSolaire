//
//  ClockSlotStoreTimeTypeDesignTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

/// Un changement de type d’heure garde le design du slot s’il convient, sinon le remplace par le design par défaut du type.
@MainActor
struct ClockSlotStoreTimeTypeDesignTests {

    private func makeDefaults() -> UserDefaults {
        let suite = "ClockSlotStoreTimeTypeDesignTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func aDesignThatSupportsTheNewTypeIsKept() throws {
        let store = ClockSlotStore(defaults: makeDefaults())
        let designSet = store.setDesign("noon00", id: "slot01")
        #expect(designSet)

        let change = store.changeTimeType(.legal, id: "slot01")

        #expect(change == ClockSlotStore.TimeTypeChange(applied: true, replacement: nil))
        let slot = try #require(store.list.slot(id: "slot01"))
        #expect(slot.timeType == .legal)
        #expect(slot.designID == "noon00")
    }

    @Test func aDesignThatCannotShowTheNewTypeIsReplacedInTheSameWrite() throws {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let designSet = store.setDesign("noon00", id: "slot01")
        #expect(designSet)

        let change = store.changeTimeType(.latin, id: "slot01")

        let expected = ClockSlotStore.DesignReplacement(from: "noon00", to: "classiclatin00")
        #expect(change == ClockSlotStore.TimeTypeChange(applied: true, replacement: expected))
        let slot = try #require(store.list.slot(id: "slot01"))
        #expect(slot.timeType == .latin)
        #expect(slot.designID == "classiclatin00")

        let reloaded = try #require(ClockSlotStore(defaults: defaults).list.slot(id: "slot01"))
        #expect(reloaded.timeType == .latin, "relu au lancement suivant")
        #expect(reloaded.designID == "classiclatin00", "le type et le design sont écrits ensemble")
    }

    @Test func theShownCycleOfTheSlotCounts() throws {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let designSet = store.setDesign("noon00", id: "slot01")
        #expect(designSet)
        let before = try #require(store.list.slot(id: "slot01"))
        defaults.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: before))

        let change = store.changeTimeType(.legal, id: "slot01")

        #expect(change == ClockSlotStore.TimeTypeChange(applied: true, replacement: nil),
                "Noon montre 12 h : il convient à l’heure légale, quel que soit le tour enregistré")
        #expect(store.list.slot(id: "slot01")?.designID == "noon00")
        #expect(defaults.integer(forKey: DialLook.key(PrefKey.cycleHours, for: before)) == 24, "le choix enregistré est intact")
    }

    @Test func theSettingsOfTheSlotAreUntouched() {
        let defaults = makeDefaults()
        let sample = SlotSettingsSnapshot(values: [
            PrefKey.cycleHours: .int(12),
            PrefKey.zeroPosition: .string("top")
        ])
        SlotSettingsKeys.apply(sample, suffix: "slot01", defaults: defaults)
        let store = ClockSlotStore(defaults: defaults)
        let designSet = store.setDesign("noon00", id: "slot01")
        #expect(designSet)

        _ = store.changeTimeType(.latin, id: "slot01")

        #expect(SlotSettingsKeys.snapshot(suffix: "slot01", defaults: defaults) == sample)
    }

    @Test func theDisplayedSlotDoesNotChange() {
        let store = ClockSlotStore(defaults: makeDefaults())
        let shown = store.currentID
        let designSet = store.setDesign("noon00", id: shown)
        #expect(designSet)

        _ = store.changeTimeType(.latin, id: shown)

        #expect(store.currentID == shown)
    }

    @Test func anUnknownSlotChangesNothingAndWritesNothing() {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let before = store.list

        let change = store.changeTimeType(.latin, id: "nope")

        #expect(change == ClockSlotStore.TimeTypeChange(applied: false, replacement: nil))
        #expect(store.list == before)
        #expect(defaults.data(forKey: ClockSlotStorage.listKey) == nil, "rien n’est écrit")
    }

    @Test func setTimeTypeStillReportsOnlyWhetherItApplied() {
        let store = ClockSlotStore(defaults: makeDefaults())
        let designSet = store.setDesign("noon00", id: "slot01")
        #expect(designSet)
        let applied = store.setTimeType(.latin, id: "slot01")
        let unknown = store.setTimeType(.latin, id: "nope")
        #expect(applied)
        #expect(!unknown)
        #expect(store.list.slot(id: "slot01")?.designID == "classiclatin00", "le remplacement a aussi lieu par cette voie")
    }
}
