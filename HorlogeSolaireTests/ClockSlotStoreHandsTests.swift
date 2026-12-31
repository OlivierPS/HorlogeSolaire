//
//  ClockSlotStoreHandsTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct ClockSlotStoreHandsTests {

    private func makeDefaults() -> UserDefaults {
        let suite = "ClockSlotStoreHandsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func setHandsChangesTheHandsAndIsPersisted() throws {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let before = try #require(store.list.slot(id: "slot02"))

        let changed = store.setHands("breguet", id: "slot02")
        #expect(changed)

        var expected = before
        expected.handsID = "breguet"
        #expect(store.list.slot(id: "slot02") == expected)

        let reloaded = ClockSlotStore(defaults: defaults)
        #expect(reloaded.list.slot(id: "slot02")?.handsID == "breguet")
    }

    @Test func refusedChangesLeaveTheListAlone() {
        let store = ClockSlotStore(defaults: makeDefaults())
        let before = store.list
        let empty = store.setHands("", id: "slot01")
        let unknown = store.setHands("breguet", id: "nope")
        #expect(!empty)
        #expect(!unknown)
        #expect(store.list == before)
    }

    @Test func theDisplayedSlotDoesNotChange() {
        let store = ClockSlotStore(defaults: makeDefaults())
        let shown = store.currentID
        let changed = store.setHands("breguet", id: shown)
        #expect(changed)
        #expect(store.currentID == shown)
    }
}
