//
//  ClockSlotStoreTimeTypeTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct ClockSlotStoreTimeTypeTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.ClockSlotStoreTimeType.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private let sample = SlotSettingsSnapshot(values: [
        PrefKey.cycleHours: .int(24),
        PrefKey.handStyle: .string("breguet")
    ])

    @Test func changingTheTimeTypeIsPersistedAndKeepsTheSlotSettings() {
        withDefaults { d in
            SlotSettingsKeys.apply(sample, suffix: "slot03", defaults: d)
            let store = ClockSlotStore(defaults: d)
            let changed = store.setTimeType(.legal, id: "slot03")
            #expect(changed)
            #expect(store.list.slot(id: "slot03")?.timeType == .legal)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot03", defaults: d) == sample,
                    "les réglages du slot ne changent pas")
            let reloaded = ClockSlotStore(defaults: d)
            #expect(reloaded.list.slot(id: "slot03")?.timeType == .legal, "relu au lancement suivant")
        }
    }

    @Test func theDisplayedSlotStaysDisplayed() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            store.select("slot03")
            let changed = store.setTimeType(.trueSolar, id: "slot03")
            #expect(changed)
            #expect(store.currentID == "slot03")
            #expect(store.currentSlot.timeType == .trueSolar)
        }
    }

    @Test func anUnknownIdentifierChangesNothing() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let before = store.list
            let changed = store.setTimeType(.latin, id: "nope")
            #expect(!changed)
            #expect(store.list == before)
            #expect(d.data(forKey: ClockSlotStorage.listKey) == nil, "rien n’est écrit")
        }
    }
}
