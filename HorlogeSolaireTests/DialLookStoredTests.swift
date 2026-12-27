//
//  DialLookStoredTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialLookStoredTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.DialLookStored.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    @Test func keyNamesFollowTheDialSchema() {
        #expect(DialLook.key(PrefKey.ringVisibility, for: .latin) == "ring.mode.latin")
        #expect(DialLook.key(PrefKey.ringTransitionDuration, for: .latin) == "ring.margin.latin")
        #expect(DialLook.key(PrefKey.ringGolden, for: .latin) == "ring.golden.latin")
        #expect(DialLook.key(PrefKey.ringUpTo, for: .latin) == "ring.upTo.latin")
        #expect(DialLook.key(PrefKey.nightStartsAt, for: .latin) == "night.startsAt.latin")
        #expect(DialLook.key(PrefKey.ringVisibility, for: .legal) == "ring.mode.legal")
    }

    @Test func emptyDefaultsGiveTheStandardRing() {
        withDefaults { d in
            for dial in TimeType.allCases {
                let look = DialLook.stored(for: dial, defaults: d)
                #expect(look.ring == SkyRingConfig.standard, "\(dial)")
                #expect(look.nightStart == .sunriseSunset, "\(dial)")
            }
        }
    }

    @Test func readsTheDialSpecificKeys() {
        withDefaults { d in
            d.set("always", forKey: DialLook.key(PrefKey.ringVisibility, for: .latin))
            d.set(60, forKey: DialLook.key(PrefKey.ringTransitionDuration, for: .latin))
            d.set(false, forKey: DialLook.key(PrefKey.ringGolden, for: .latin))
            d.set("astronomical", forKey: DialLook.key(PrefKey.ringUpTo, for: .latin))
            d.set("nautical", forKey: DialLook.key(PrefKey.nightStartsAt, for: .latin))
            let look = DialLook.stored(for: .latin, defaults: d)
            #expect(look.ring == SkyRingConfig(visibility: .always, transitionDuration: .sixtyMinutes,
                                               showsGoldenHour: false, upTo: .astronomical))
            #expect(look.nightStart == .nautical)
        }
    }

    @Test func dialsAreIndependent() {
        withDefaults { d in
            d.set("never", forKey: DialLook.key(PrefKey.ringVisibility, for: .latin))
            d.set("civil", forKey: DialLook.key(PrefKey.nightStartsAt, for: .latin))
            let legal = DialLook.stored(for: .legal, defaults: d)
            #expect(legal.ring == SkyRingConfig.standard)
            #expect(legal.nightStart == .sunriseSunset)
            #expect(DialLook.stored(for: .latin, defaults: d).ring.visibility == .never)
        }
    }

    @Test func invalidValuesFallBackToTheDefaults() {
        withDefaults { d in
            d.set("sometimes", forKey: DialLook.key(PrefKey.ringVisibility, for: .legal))
            d.set(45, forKey: DialLook.key(PrefKey.ringTransitionDuration, for: .legal))
            d.set("dusk", forKey: DialLook.key(PrefKey.ringUpTo, for: .legal))
            d.set("midnight", forKey: DialLook.key(PrefKey.nightStartsAt, for: .legal))
            let look = DialLook.stored(for: .legal, defaults: d)
            #expect(look.ring == SkyRingConfig.standard)
            #expect(look.nightStart == .sunriseSunset)
        }
    }

    @Test func forSavedDialReadsTheSavedDialSettings() {
        withDefaults { d in
            d.set(TimeType.latin.rawValue, forKey: PrefKey.dial)
            d.set("never", forKey: DialLook.key(PrefKey.ringVisibility, for: .latin))
            #expect(DialLook.forSavedDial(defaults: d).ring.visibility == .never)
        }
    }
}
