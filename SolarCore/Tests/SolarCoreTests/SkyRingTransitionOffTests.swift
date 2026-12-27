//
//  SkyRingTransitionOffTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//


//
//  SkyRingTransitionOffTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Testing
@testable import SolarCore

@Suite struct SkyRingTransitionOffTests {
    private let transitions = [SkyTransition(start: 100, end: 160)]

    private func opacity(_ minute: Double, transitionDuration: RingTransitionDuration) -> Double {
        SkyRingOpacity.opacity(transitions: transitions, at: minute, transitionDurationMinutes: transitionDuration.minutes)
    }

    @Test func offIsTheFirstChoiceAndHasNoDuration() {
        #expect(RingTransitionDuration.allCases.first == .off)
        #expect(RingTransitionDuration.off.minutes == 0)
    }

    @Test func offShowsTheRingExactlyDuringTheTransition() {
        #expect(opacity(99.9, transitionDuration: .off) == 0)
        #expect(opacity(100, transitionDuration: .off) == 1)
        #expect(opacity(130, transitionDuration: .off) == 1)
        #expect(opacity(160, transitionDuration: .off) == 1)
        #expect(opacity(160.1, transitionDuration: .off) == 0)
    }

    @Test func otherDurationsStillFade() {
        let before = opacity(95, transitionDuration: .tenMinutes)
        #expect(before > 0 && before < 1)
        let after = opacity(165, transitionDuration: .tenMinutes)
        #expect(after > 0 && after < 1)
    }
}
