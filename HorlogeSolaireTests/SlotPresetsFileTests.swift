//
//  SlotPresetsFileTests.swift
//  HorlogeSolaireTests
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Testing
import Foundation
import SolarCore
@testable import HorlogeSolaire

/// Le vrai fichier `SlotPresets.json` (celui de l’app). Ces tests sont stricts : une erreur d’édition,
/// même tolérée par le chargeur, les fait échouer.
@MainActor
struct SlotPresetsFileTests {
    private let expectedIDs = ["solar", "solar-minimalist", "legal", "legal-minimalist",
                               "latin-24h", "latin-switching"]

    private let catalog = SlotPresetCatalog.load(from: .main)

    @Test func theFileLoadsWithoutAnyRejection() {
        #expect(catalog.rejections.isEmpty, "\(catalog.rejections)")
        #expect(catalog.presets.map(\.id) == expectedIDs)
    }

    @Test func theMenuStaysShortWithDistinctNames() {
        let english = catalog.presets.compactMap { $0.names["en"] }
        #expect(english.count == catalog.presets.count)
        #expect(Set(english).count == english.count)
        #expect(catalog.presets.count <= 10)
    }

    @Test func theHandsFollowThePresetTypeAndAreKnown() {
        for preset in catalog.presets {
            let expected: String? = preset.timeType == .trueSolar ? nil : "breguet"
            #expect(preset.hands == expected, "\(preset.id)")
            #expect(preset.hands.map { id in ClassicHandSet.standard.contains { $0.id == id } } ?? true, "\(preset.id)")
        }
    }

    @Test func everyPresetReferencesADesignOfTheCatalog() {
        let known = Set(DialDesignCatalog.designs.map { $0.id })
        for preset in catalog.presets {
            #expect(known.contains(preset.reference), "\(preset.id)")
        }
    }

    @Test func everyPresetDesignSupportsItsTimeTypeAndHours() {
        for preset in catalog.presets {
            let design = DialDesignCatalog.design(id: preset.reference)
            guard case let .int(hours)? = preset.settings.values[PrefKey.cycleHours],
                  let cycle = CycleHours(rawValue: hours) else {
                Issue.record("\(preset.id): pas de tour de cadran")
                continue
            }
            #expect(design.capabilities.supports(preset.timeType, cycleHours: cycle), "\(preset.id)")
        }
    }

    @Test func eachPresetHasItsTimeType() {
        let types = Dictionary(uniqueKeysWithValues: catalog.presets.map { ($0.id, $0.timeType) })
        #expect(types["solar"] == .trueSolar)
        #expect(types["solar-minimalist"] == .trueSolar)
        #expect(types["legal"] == .legal)
        #expect(types["legal-minimalist"] == .legal)
        #expect(types["latin-24h"] == .latin)
        #expect(types["latin-switching"] == .latin)
    }

    @Test func latinPresetsHaveOneHandAndSwitchingZeroOthersTwoHandsAndBottom() {
        for preset in catalog.presets {
            let isLatin = preset.timeType == .latin
            #expect(preset.settings.values[PrefKey.twoHands] == .bool(!isLatin), "\(preset.id)")
            let zero = isLatin ? ZeroPosition.switching : ZeroPosition.bottom
            #expect(preset.settings.values[PrefKey.zeroPosition] == .string(zero.rawValue), "\(preset.id)")
        }
    }

    @Test func theHoursFollowThePresetNames() {
        let hours = Dictionary(uniqueKeysWithValues: catalog.presets.map { ($0.id, $0.settings.values[PrefKey.cycleHours]) })
        #expect(hours["latin-24h"] == .int(24))
        #expect(hours["latin-switching"] == .int(12))
        #expect(hours["solar"] == .int(12))
        #expect(hours["legal"] == .int(12))
    }

    @Test func everyPresetCanBeAppliedAndReadBackLikeASlot() {
        let name = "test.SlotPresetsFile.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let slot = ClockSlotList.initial().firstActive

        for preset in catalog.presets {
            SlotSettingsKeys.apply(preset.settings, suffix: slot.id, defaults: defaults)
            #expect(SlotSettingsKeys.snapshot(suffix: slot.id, defaults: defaults) == preset.settings, "\(preset.id)")

            let look = DialLook.stored(for: slot, defaults: defaults)
            let values = preset.settings.values
            #expect(values[PrefKey.dayNight] == SlotSettingValue.string(look.dayNight.rawValue), "\(preset.id)")
            #expect(values[PrefKey.cycleHours] == SlotSettingValue.int(look.cycleHours.rawValue), "\(preset.id)")
            #expect(values[PrefKey.zeroPosition] == SlotSettingValue.string(look.zeroPosition.rawValue), "\(preset.id)")
            #expect(values[PrefKey.twoHands] == SlotSettingValue.bool(look.twoHands), "\(preset.id)")
            #expect(values[PrefKey.ringVisibility] == SlotSettingValue.string(look.ring.visibility.rawValue), "\(preset.id)")
            #expect(values[PrefKey.ringTransitionDuration] == SlotSettingValue.int(look.ring.transitionDuration.rawValue), "\(preset.id)")
            #expect(values[PrefKey.ringGolden] == SlotSettingValue.bool(look.ring.showsGoldenHour), "\(preset.id)")
            #expect(values[PrefKey.ringUpTo] == SlotSettingValue.string(look.ring.upTo.rawValue), "\(preset.id)")
            #expect(values[PrefKey.nightStartsAt] == SlotSettingValue.string(look.nightStart.rawValue), "\(preset.id)")

            let display = DialDisplay.stored(for: slot, defaults: defaults)
            #expect(values[DialDisplay.keyBase] == SlotSettingValue.int(display.rawValue), "\(preset.id)")
        }
    }
}
