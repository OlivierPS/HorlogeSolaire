//
//  ClockSlotStoreDesignTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct ClockSlotStoreDesignTests {

    private func makeDefaults() -> UserDefaults {
        let suite = "ClockSlotStoreDesignTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func setDesignChangesTheDesignAndIsPersisted() throws {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let before = try #require(store.list.slot(id: "slot02"))

        let changed = store.setDesign("classic01", id: "slot02")
        #expect(changed)

        var expected = before
        expected.designID = "classic01"
        #expect(store.list.slot(id: "slot02") == expected)

        let reloaded = ClockSlotStore(defaults: defaults)
        #expect(reloaded.list.slot(id: "slot02")?.designID == "classic01")
    }

    @Test func refusedChangesLeaveTheListAlone() {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let before = store.list
        let empty = store.setDesign("", id: "slot01")
        let unknown = store.setDesign("classic01", id: "nope")
        #expect(!empty)
        #expect(!unknown)
        #expect(store.list == before)
    }

    @Test func theDisplayedSlotDoesNotChange() {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let shown = store.currentID
        let changed = store.setDesign("classic01", id: shown)
        #expect(changed)
        #expect(store.currentID == shown)
    }
}
