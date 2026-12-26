//
//  SkyRingFadeOffTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//


//
//  SkyRingFadeOffTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Testing
@testable import SolarCore

@Suite struct SkyRingFadeOffTests {
    private let transitions = [SkyTransition(start: 100, end: 160)]

    private func opacity(_ minute: Double, fade: RingFade) -> Double {
        SkyRingOpacity.opacity(transitions: transitions, at: minute, fadeMinutes: fade.minutes)
    }

    @Test func offIsTheFirstChoiceAndHasNoDuration() {
        #expect(RingFade.allCases.first == .off)
        #expect(RingFade.off.minutes == 0)
    }

    @Test func offShowsTheRingExactlyDuringTheTransition() {
        #expect(opacity(99.9, fade: .off) == 0)
        #expect(opacity(100, fade: .off) == 1)
        #expect(opacity(130, fade: .off) == 1)
        #expect(opacity(160, fade: .off) == 1)
        #expect(opacity(160.1, fade: .off) == 0)
    }

    @Test func otherDurationsStillFade() {
        let before = opacity(95, fade: .tenMinutes)
        #expect(before > 0 && before < 1)
        let after = opacity(165, fade: .tenMinutes)
        #expect(after > 0 && after < 1)
    }
}
