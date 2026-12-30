//
//  ClockSlotStoreTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct ClockSlotStoreTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.ClockSlotStore.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private let sample = SlotSettingsSnapshot(values: [
        PrefKey.cycleHours: .int(24),
        PrefKey.handStyle: .string("breguet")
    ])

    // MARK: - Lancement

    @Test func freshDefaultsGiveTheInitialListAndTheFirstSlot() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let list = store.list
            #expect(list == ClockSlotList.initial())
            #expect(store.currentID == "slot01")
            #expect(store.currentSlot.timeType == .trueSolar)
            #expect(d.data(forKey: ClockSlotStorage.listKey) == nil, "rien n’est écrit tant que rien ne change")
        }
    }

    @Test func corruptDataFallsBackToTheInitialList() {
        withDefaults { d in
            d.set(Data("[1,2]".utf8), forKey: ClockSlotStorage.listKey)
            let store = ClockSlotStore(defaults: d)
            let list = store.list
            #expect(list == ClockSlotList.initial())
        }
    }

    @Test func savedCurrentSlotIsRepairedAtLaunch() {
        withDefaults { d in
            var list = ClockSlotList.initial()
            let changed = list.setActive(false, id: "slot02")
            #expect(changed)
            ClockSlotStorage.save(list, currentID: "slot02", in: d)
            let inactive = ClockSlotStore(defaults: d).currentID
            #expect(inactive == "slot03", "inactif : le suivant actif")
            d.set("nope", forKey: ClockSlotStorage.currentKey)
            let unknown = ClockSlotStore(defaults: d).currentID
            #expect(unknown == "slot01", "inconnu : le premier actif")
            d.set("slot04", forKey: ClockSlotStorage.currentKey)
            let valid = ClockSlotStore(defaults: d).currentID
            #expect(valid == "slot04")
        }
    }

    // MARK: - Persistance

    @Test func everyChangeIsPersistedAndReadBackAtTheNextLaunch() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let added = store.add(timeType: .latin, name: "Nuit")
            let renamed = store.rename(id: "slot01", to: "Matin")
            let moved = store.move(id: "slot05", to: 0)
            let deactivated = store.setActive(false, id: "slot02")
            store.select("slot03")
            #expect(added?.id == "slot05")
            #expect(renamed && moved && deactivated)

            let reloaded = ClockSlotStore(defaults: d)
            let before = store.list
            let after = reloaded.list
            #expect(before == after)
            #expect(reloaded.currentID == "slot03")
            #expect(after.slots.first?.id == "slot05")
            #expect(after.slot(id: "slot01")?.name == "Matin")
        }
    }

    @Test func theListIsNotReadAgainOnceLoaded() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            var other = ClockSlotList.initial()
            let removed = other.remove(id: "slot04")
            #expect(removed)
            ClockSlotStorage.save(other, currentID: "slot01", in: d)
            let list = store.list
            #expect(list == ClockSlotList.initial(), "la liste en mémoire ne change pas toute seule")
        }
    }

    @Test func refusedChangesLeaveEverythingUntouched() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            for id in ["slot01", "slot02", "slot03"] {
                let changed = store.setActive(false, id: id)
                #expect(changed)
            }
            let before = d.data(forKey: ClockSlotStorage.listKey)
            let listBefore = store.list
            let removeLast = store.remove(id: "slot04")
            let deactivateLast = store.setActive(false, id: "slot04")
            let unknown = store.rename(id: "nope", to: "x")
            #expect(!removeLast && !deactivateLast && !unknown)
            #expect(d.data(forKey: ClockSlotStorage.listKey) == before)
            let listAfter = store.list
            #expect(listBefore == listAfter)
        }
    }

    // MARK: - Dépôt d’un slot sur un autre

    @Test func movingOntoAnotherSlotIsPersistedAndKeepsTheDisplayedSlot() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            store.select("slot03")
            let moved = store.move(id: "slot03", onto: "slot01")
            #expect(moved)
            let ids = store.list.slots.map { $0.id }
            #expect(ids == ["slot03", "slot01", "slot02", "slot04"])
            #expect(store.currentID == "slot03", "le slot affiché ne change pas en changeant de place")
            let reloaded = ClockSlotStore(defaults: d)
            let before = store.list
            let after = reloaded.list
            #expect(before == after)
            #expect(reloaded.currentID == "slot03")
        }
    }

    @Test func movingOntoAnUnknownSlotChangesNothing() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let moved = store.move(id: "slot01", onto: "nope")
            #expect(!moved)
            #expect(d.data(forKey: ClockSlotStorage.listKey) == nil, "rien n’est écrit")
            let list = store.list
            #expect(list == ClockSlotList.initial())
        }
    }

    @Test func movingOntoAnotherSlotLeavesTheScrollOrderCoherent() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let deactivated = store.setActive(false, id: "slot02")
            #expect(deactivated)
            let moved = store.move(id: "slot01", onto: "slot03")
            #expect(moved)
            store.select("slot03")
            #expect(store.nextSlot.id == "slot01")
            #expect(store.previousSlot.id == "slot04")
        }
    }

    // MARK: - Slot affiché

    @Test func selectOnlyAcceptsAnActiveKnownSlot() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            store.select("slot03")
            #expect(store.currentID == "slot03")
            #expect(d.string(forKey: ClockSlotStorage.currentKey) == "slot03")
            let deactivated = store.setActive(false, id: "slot02")
            #expect(deactivated)
            store.select("slot02")
            store.select("nope")
            #expect(store.currentID == "slot03")
        }
    }

    @Test func navigationQueriesDoNotChangeTheCurrentSlot() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            #expect(store.nextSlot.id == "slot02")
            #expect(store.previousSlot.id == "slot04")
            #expect(store.currentID == "slot01")
            store.select("slot04")
            #expect(store.nextSlot.id == "slot01", "retour au début")
        }
    }

    @Test func deactivatingTheCurrentSlotMovesToTheNextActiveOne() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            store.select("slot03")
            let changed = store.setActive(false, id: "slot03")
            #expect(changed)
            #expect(store.currentID == "slot04")
            #expect(store.activeCount == 3)
        }
    }

    // MARK: - Suppression et duplication

    @Test func removingASlotDeletesItsSettingsAndMovesOnIfItWasDisplayed() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot03", defaults: d)
            SlotSettingsKeys.apply(sample, suffix: "slot02", defaults: d)
            let store = ClockSlotStore(defaults: d)
            store.select("slot03")
            let removed = store.remove(id: "slot03")
            #expect(removed)
            #expect(store.currentID == "slot04")
            #expect(store.list.slot(id: "slot03") == nil)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot03", defaults: d).values.isEmpty)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot02", defaults: d) == sample)
        }
    }

    @Test func duplicatingASlotCopiesItsSettings() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot03", defaults: d)
            let store = ClockSlotStore(defaults: d)
            let copy = store.duplicate(id: "slot03")
            #expect(copy?.id == "slot05")
            #expect(SlotSettingsKeys.snapshot(suffix: "slot05", defaults: d) == sample)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot03", defaults: d) == sample)
            let ids = store.list.slots.map { $0.id }
            #expect(ids == ["slot01", "slot02", "slot03", "slot05", "slot04"])
        }
    }
}
