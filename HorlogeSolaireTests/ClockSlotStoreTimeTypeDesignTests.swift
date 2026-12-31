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

/// Un changement de type d’heure ne change que le type : le design, le jeu d’aiguilles et les réglages enregistrés restent,
/// et le slot montre leur résolution.
@MainActor
struct ClockSlotStoreTimeTypeDesignTests {

    private func makeDefaults() -> UserDefaults {
        let suite = "ClockSlotStoreTimeTypeDesignTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func changingTheTypeNeverChangesTheChoicesOfTheSlot() throws {
        let store = ClockSlotStore(defaults: makeDefaults())
        let designSet = store.setDesign("noon00", id: "slot01")
        let handsSet = store.setHands("long", id: "slot01")
        #expect(designSet && handsSet)

        let applied = store.setTimeType(.latin, id: "slot01")

        #expect(applied)
        let slot = try #require(store.list.slot(id: "slot01"))
        #expect(slot.timeType == .latin)
        #expect(slot.designID == "noon00", "le choix enregistré reste")
        #expect(slot.handsID == "long")
        #expect(slot.shownDesignID == "classiclatin01", "ce que le slot montre : Noon est noir, son repli aussi")
    }

    @Test func theChoiceComesBackWithATypeThatAllowsIt() throws {
        let store = ClockSlotStore(defaults: makeDefaults())
        let designSet = store.setDesign("noon00", id: "slot01")
        #expect(designSet)
        _ = store.setTimeType(.latin, id: "slot01")

        _ = store.setTimeType(.legal, id: "slot01")

        let slot = try #require(store.list.slot(id: "slot01"))
        #expect(slot.shownDesignID == "noon00")
    }

    @Test func aDarkDesignKeepsItsToneInTheOtherHourSystem() throws {
        let store = ClockSlotStore(defaults: makeDefaults())
        let designSet = store.setDesign("classic01", id: "slot01")
        #expect(designSet)

        _ = store.setTimeType(.latin, id: "slot01")

        let slot = try #require(store.list.slot(id: "slot01"))
        #expect(slot.designID == "classic01")
        #expect(slot.shownDesignID == "classiclatin01")
    }

    @Test func theChoicesSurviveARestart() throws {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let designSet = store.setDesign("noon00", id: "slot01")
        #expect(designSet)
        _ = store.setTimeType(.latin, id: "slot01")

        let reloaded = try #require(ClockSlotStore(defaults: defaults).list.slot(id: "slot01"))

        #expect(reloaded.timeType == .latin)
        #expect(reloaded.designID == "noon00")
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

        _ = store.setTimeType(.latin, id: "slot01")

        #expect(SlotSettingsKeys.snapshot(suffix: "slot01", defaults: defaults) == sample)
    }

    @Test func theDisplayedSlotDoesNotChange() {
        let store = ClockSlotStore(defaults: makeDefaults())
        let shown = store.currentID

        _ = store.setTimeType(.latin, id: shown)

        #expect(store.currentID == shown)
    }

    @Test func anUnknownSlotChangesNothingAndWritesNothing() {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let before = store.list

        let applied = store.setTimeType(.latin, id: "nope")

        #expect(!applied)
        #expect(store.list == before)
        #expect(defaults.data(forKey: ClockSlotStorage.listKey) == nil, "rien n’est écrit")
    }
}
