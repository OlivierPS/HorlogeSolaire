//
//  DialDisplayPlaceTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialDisplayPlaceTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.DialDisplayPlace.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private let slot = ClockSlot(id: "slot01", timeType: .legal)
    private let other = ClockSlot(id: "slot02", timeType: .legal)

    @Test func enablingPlaceAddsItAndKeepsTheOtherOptions() {
        withDefaults { d in
            let before: DialDisplay = [.readout, .condition]
            d.set(before.rawValue, forKey: DialDisplay.key(for: slot))
            let result = DialDisplay.enablePlace(for: slot, defaults: d)
            #expect(result == [.readout, .condition, .place])
            #expect(DialDisplay.stored(for: slot, defaults: d) == result, "écrit")
        }
    }

    @Test func anAlreadyActiveOptionIsLeftAlone() {
        withDefaults { d in
            let before: DialDisplay = [.readout, .place]
            d.set(before.rawValue, forKey: DialDisplay.key(for: slot))
            let result = DialDisplay.enablePlace(for: slot, defaults: d)
            #expect(result == before)
            #expect(d.integer(forKey: DialDisplay.key(for: slot)) == before.rawValue)
        }
    }

    @Test func withoutAnySettingNothingIsWrittenBecauseThePlaceIsOnByDefault() {
        withDefaults { d in
            #expect(DialDisplay.firstLaunch(for: .legal).contains(.place))
            let result = DialDisplay.enablePlace(for: slot, defaults: d)
            #expect(result == DialDisplay.firstLaunch(for: .legal))
            #expect(d.object(forKey: DialDisplay.key(for: slot)) == nil, "rien n’est écrit")
        }
    }

    @Test func otherSlotsAreNotTouched() {
        withDefaults { d in
            let before: DialDisplay = [.readout]
            d.set(before.rawValue, forKey: DialDisplay.key(for: slot))
            d.set(before.rawValue, forKey: DialDisplay.key(for: other))
            DialDisplay.enablePlace(for: slot, defaults: d)
            #expect(d.integer(forKey: DialDisplay.key(for: other)) == before.rawValue)
        }
    }
}
