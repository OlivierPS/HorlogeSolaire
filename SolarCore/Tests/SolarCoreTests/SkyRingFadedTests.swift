//
//  SkyRingFadedTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Testing
@testable import SolarCore

@Suite struct SkyRingFadedTests {
    private func ring(opacity: Double = 1) -> SkyRing {
        var zones = [SkyZone?](repeating: nil, count: 360)
        for k in 10..<20 { zones[k] = .civil }
        return SkyRing(zones: zones, opacity: opacity)
    }

    @Test func defaultOpacityIsOne() {
        #expect(ring().opacity == 1)
        #expect(SkyRing.empty.opacity == 1)
    }

    @Test func opacityIsClamped() {
        #expect(ring(opacity: 2).opacity == 1)
        #expect(ring(opacity: -1).opacity == 0)
    }

    @Test func withOpacityKeepsTheContent() {
        let full = ring()
        let faded = full.withOpacity(0.4)
        #expect(faded.zones == full.zones)
        #expect(faded.arcs == full.arcs)
        #expect(faded.opacity == 0.4)
        #expect(faded != full)
    }

    @Test func fadedRingOfAVisibleFrame() {
        let frame = SkyRingFrame(ring: ring(), opacity: 0.25)
        #expect(frame.fadedRing.opacity == 0.25)
        #expect(frame.fadedRing.arcs == ring().arcs)
    }

    @Test func fadedRingOfAHiddenFrameIsInvisible() {
        let faded = SkyRingFrame.hidden.fadedRing
        #expect(faded.opacity == 0)
        #expect(faded.arcs.isEmpty)
    }
}
