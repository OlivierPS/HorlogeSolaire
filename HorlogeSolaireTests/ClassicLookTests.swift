//
//  ClassicLookTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import Testing
@testable import HorlogeSolaire

/// Les couleurs de Classic : celles d’origine, et la manière dont un design reçoit les siennes.
@MainActor
struct ClassicLookTests {

    @Test func theTwoLooksShareTheirBezelAndTheirTicksOnTheSky() {
        #expect(ClassicLook.light.bezel == ClassicLook.dark.bezel)
        #expect(ClassicLook.light.rim == ClassicLook.dark.rim)
        #expect(ClassicLook.light.pin == ClassicLook.dark.pin)
        #expect(ClassicLook.light.tickOnLightZone == ClassicLook.dark.tickOnLightZone)
        #expect(ClassicLook.light.tickOnDarkZone == ClassicLook.dark.tickOnDarkZone)
    }

    @Test func theKeyColorsAreThoseOfTheOriginalDrawing() {
        #expect(ClassicLook.light.tickHour == Color.oklch(0.25, 0.012, 254))
        #expect(ClassicLook.light.hands.pivot == Color.oklch(0.60, 0.11, 84))
        #expect(ClassicLook.dark.tickHour == Palette.ivory)
        #expect(ClassicLook.dark.hands.pivot == Palette.gold)
        #expect(ClassicLook.dark.dateWindow.shadowAlpha == 0.75)
        #expect(ClassicLook.light.dateWindow.lipAlpha == 0.9)
        #expect(ClassicLook.light.ringUnderlay != nil && ClassicLook.dark.ringUnderlay == nil)
    }

    @Test func theSwatchesNameEveryRoleOnce() {
        for look in [ClassicLook.light, ClassicLook.dark] {
            let names = look.swatches.map { $0.name }
            #expect(Set(names).count == names.count)
            #expect(names.contains("tickHour") && names.contains("hands.pivot") && names.contains("bezel"))
        }
    }

    @Test func aDesignUsesItsOwnLooksWhenGivenAndTheOnesOfItsStyleOtherwise() {
        let light = ClassicDesign(style: .light)
        #expect(light.theme(variant: .day).tickHour == ClassicLook.light.tickHour)
        #expect(light.theme(variant: .night).tickHour == ClassicLook.dark.tickHour)
        #expect(ClassicDesign(style: .dark).theme(variant: .day).tickHour == ClassicLook.dark.tickHour)

        let custom = ClassicDesign(style: .light, look: .dark, nightLook: .light)
        #expect(custom.theme(variant: .day).tickHour == ClassicLook.dark.tickHour)
        #expect(custom.theme(variant: .night).tickHour == ClassicLook.light.tickHour)
    }
}
