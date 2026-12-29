//
//  ClockSlotStorePresetTests.swift
//  HorlogeSolaireTests
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct ClockSlotStorePresetTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) throws -> Void) rethrows {
        let name = "test.ClockSlotStorePreset.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    private let settings = SlotSettingsSnapshot(values: [
        PrefKey.cycleHours: .int(24),
        PrefKey.handStyle: .string("breguet"),
        PrefKey.twoHands: .bool(false)
    ])

    private func makePreset(hands: String? = nil, variant: String? = nil) -> SlotPreset {
        SlotPreset(id: "latin-24h",
                   names: ["en": "Latin, 24h", "fr": "Latin, 24 h"],
                   timeType: .latin,
                   reference: "classic01",
                   hands: hands,
                   variant: variant,
                   settings: settings)
    }

    @Test func addingAPresetCreatesTheSlotAndCopiesItsSettings() throws {
        try withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let slot = try #require(store.add(preset: makePreset(hands: "hands01", variant: "ivory"), language: "fr"))
            #expect(slot.id == "slot05")
            #expect(slot.name == "Latin, 24 h")
            #expect(slot.timeType == .latin)
            #expect(slot.designID == "classic01")
            #expect(slot.handsID == "hands01")
            #expect(slot.variantID == "ivory")
            #expect(slot.place == nil)
            #expect(slot.isActive)
            #expect(SlotSettingsKeys.snapshot(suffix: slot.id, defaults: d) == settings)
            let list = store.list
            #expect(list.count == 5)
            #expect(list.slots.last == slot)
        }
    }

    @Test func theNameFallsBackToEnglish() throws {
        try withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let slot = try #require(store.add(preset: makePreset(), language: "de"))
            #expect(slot.name == "Latin, 24h")
        }
    }

    @Test func absentHandsAndVariantTakeTheDefaults() throws {
        try withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let slot = try #require(store.add(preset: makePreset(), language: "en"))
            #expect(slot.handsID == nil)
            #expect(slot.variantID == ClockSlot.defaultVariantID)
        }
    }

    @Test func theNewSlotIsPersistedButNotDisplayed() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            let added = store.add(preset: makePreset(), language: "en")
            #expect(added != nil)
            #expect(store.currentID == "slot01")
            let reloaded = ClockSlotStore(defaults: d)
            let before = store.list
            let after = reloaded.list
            #expect(before == after)
        }
    }

    @Test func otherSlotsAreLeftUntouched() {
        withDefaults { d in
            let other = SlotSettingsSnapshot(values: [PrefKey.cycleHours: .int(12)])
            SlotSettingsKeys.apply(other, suffix: "slot03", defaults: d)
            let store = ClockSlotStore(defaults: d)
            let added = store.add(preset: makePreset(), language: "en")
            #expect(added != nil)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot03", defaults: d) == other)
            #expect(SlotSettingsKeys.snapshot(suffix: "slot01", defaults: d).values.isEmpty)
        }
    }

    @Test func nothingIsWrittenAtTheCeiling() {
        withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            while store.list.canAdd { store.add(timeType: .legal) }
            let before = store.list
            let refused = store.add(preset: makePreset(), language: "en")
            #expect(refused == nil)
            let after = store.list
            #expect(before == after)
            let nextID = String(format: "slot%02d", before.nextSerial)
            #expect(SlotSettingsKeys.snapshot(suffix: nextID, defaults: d).values.isEmpty)
        }
    }

    @Test func everyBundledPresetMakesAMatchingSlot() throws {
        let catalog = SlotPresetCatalog.load(from: .main)
        #expect(!catalog.presets.isEmpty)
        try withDefaults { d in
            let store = ClockSlotStore(defaults: d)
            for preset in catalog.presets {
                let slot = try #require(store.add(preset: preset, language: "en"), "\(preset.id)")
                #expect(slot.name == preset.title(forLanguage: "en"), "\(preset.id)")
                #expect(slot.timeType == preset.timeType, "\(preset.id)")
                #expect(SlotSettingsKeys.snapshot(suffix: slot.id, defaults: d) == preset.settings, "\(preset.id)")
            }
        }
    }
}
