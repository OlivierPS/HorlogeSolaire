//
//  NoonLookTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import Testing
@testable import HorlogeSolaire

/// Les couleurs de Noon : toutes dans `NoonLook`, avec les valeurs d’origine.
@MainActor
struct NoonLookTests {

    @Test func theDayLookKeepsItsGoldHands() {
        #expect(NoonLook.day.handLight == Color.oklch(0.873, 0.071, 87))
        #expect(NoonLook.day.handDark == Color.oklch(0.657, 0.082, 84))
        #expect(NoonLook.day.handEdge == Color.oklch(0.257, 0.024, 77))
        #expect(NoonLook.day.bezelMid == Color.oklch(0.792, 0.086, 84))
        #expect(NoonLook.day.hub == NoonLook.day.bezelMid)
        #expect(NoonLook.day.glow == nil)
    }

    @Test func theNightLookHasAGlowAndItBrightensWithTheBrightness() {
        #expect(NoonLook.night(brightness: 1).glow != nil)
        #expect(NoonLook.night(brightness: 0.5).handLight != NoonLook.night(brightness: 1).handLight)
        #expect(NoonLook.resolve(.night, nightHandBrightness: 1).glow != nil)
        #expect(NoonLook.resolve(.day, nightHandBrightness: 0.3).glow == nil)
    }

    @Test func theSymbolColorsAreTheOriginalOnes() {
        #expect(NoonLook.sun == Color.oklch(0.792, 0.086, 84))
        #expect(NoonLook.moon == Color.oklch(0.88, 0.03, 255))
        #expect(NoonLook.separatorLine == Color.oklch(0.948, 0.019, 83))
    }
}
