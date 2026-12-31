//
//  DialLookShownCycleTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

/// Le tour de cadran que montre un slot : l’enregistré, sauf si le design ne sait pas le dessiner ; jamais perdu.
@MainActor
struct DialLookShownCycleTests {

    private func makeDefaults() -> UserDefaults {
        let suite = "DialLookShownCycleTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func aSupportedCycleIsShownAsStored() throws {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let slot = try #require(store.list.slot(id: "slot01"))
        #expect(DialLook.stored(for: slot, defaults: defaults).cycleHours == .twelve, "à défaut : 12 h")

        defaults.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: slot))

        let look = DialLook.stored(for: slot, defaults: defaults)
        #expect(look.cycleHours == .twentyFour)
        #expect(look.layout(for: slot).cycleHours == .twentyFour)
    }

    @Test func aDesignThatDraws12HoursOnlyShows12HoursAndTheChoiceComesBackWithAnotherDesign() throws {
        let defaults = makeDefaults()
        let store = ClockSlotStore(defaults: defaults)
        let first = try #require(store.list.slot(id: "slot01"))
        defaults.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: first))

        let noonSet = store.setDesign("noon00", id: "slot01")
        #expect(noonSet)
        let withNoon = try #require(store.list.slot(id: "slot01"))
        let shown = DialLook.stored(for: withNoon, defaults: defaults)
        #expect(shown.cycleHours == .twelve)
        #expect(shown.layout(for: withNoon).cycleHours == .twelve, "le calcul reçoit le tour affiché")
        #expect(defaults.integer(forKey: DialLook.key(PrefKey.cycleHours, for: withNoon)) == 24, "le choix enregistré est intact")

        let classicSet = store.setDesign("classic00", id: "slot01")
        #expect(classicSet)
        let withClassic = try #require(store.list.slot(id: "slot01"))
        #expect(DialLook.stored(for: withClassic, defaults: defaults).cycleHours == .twentyFour, "rien n’a été perdu")
    }
}
