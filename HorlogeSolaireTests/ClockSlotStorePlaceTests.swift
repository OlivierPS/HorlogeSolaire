//
//  ClockSlotStorePlaceTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct ClockSlotStorePlaceTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.ClockSlotStorePlace.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private let tokyo = PlaceRecord(name: "Tokyo", latitudeDeg: 35.6762, longitudeDeg: 139.6503,
                                    timeZoneIdentifier: "Asia/Tokyo")
    private let sample = SlotSettingsSnapshot(values: [
        PrefKey.cycleHours: .int(24),
        PrefKey.handStyle: .string("breguet")
    ])

    @Test func theSlotPlaceIsPersistedAndReadAgainAtTheNextLaunch() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let set = store.setPlace(tokyo, id: "slot02")
            #expect(set)
            #expect(store.list.slot(id: "slot02")?.place == tokyo)
            let reloaded = ClockSlotStore(defaults: d)
            #expect(reloaded.list.slot(id: "slot02")?.place == tokyo)
        }
    }

    @Test func nilMakesTheSlotFollowHomeAgain() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            store.setPlace(tokyo, id: "slot02")
            let cleared = store.setPlace(nil, id: "slot02")
            #expect(cleared)
            #expect(ClockSlotStore(defaults: d).list.slot(id: "slot02")?.place == nil)
        }
    }

    @Test func theSlotSettingsAndTheDisplayedSlotDoNotChange() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot03", defaults: d)
            let store = ClockSlotStore(defaults: d)
            store.select("slot03")
            let set = store.setPlace(tokyo, id: "slot03")
            #expect(set)
            #expect(store.currentID == "slot03")
            #expect(SlotSettingsKeys.snapshot(suffix: "slot03", defaults: d) == sample)
        }
    }

    @Test func anUnknownIdentifierOrAnInvalidPlaceChangesNothing() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let before = store.list
            let invalid = PlaceRecord(name: "Bad", latitudeDeg: 95, longitudeDeg: 0, timeZoneIdentifier: "Europe/Zurich")
            let unknown = store.setPlace(tokyo, id: "nope")
            let refused = store.setPlace(invalid, id: "slot01")
            #expect(!unknown)
            #expect(!refused)
            #expect(store.list == before)
            #expect(d.data(forKey: ClockSlotStorage.listKey) == nil, "rien n’est écrit")
        }
    }
}
