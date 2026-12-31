//
//  DialDesignThemeTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import Testing
import SolarCore
@testable import HorlogeSolaire

/// La variante que décide le moteur, et les couleurs que Classic en tire.
@MainActor
struct DialDesignThemeTests {
    private static let indicators: [DayNightStyle] = [.off, .symbol, .background]
    private static let phases: [Bool?] = [true, false, nil]

    private func isDark(_ theme: ClassicLook) -> Bool { theme.tickHour == ClassicLook.dark.tickHour }

    @Test func theTwoThemesAreDistinguishable() {
        #expect(ClassicLook.light.tickHour != ClassicLook.dark.tickHour)
        #expect(ClassicLook.light.secondHand != ClassicLook.dark.secondHand)
    }

    @Test func theVariantIsNightOnlyWithTheBackgroundIndicatorAfterSunset() {
        for indicator in Self.indicators {
            for phase in Self.phases {
                let expected: DialVariant = indicator == .background && phase == false ? .night : .day
                #expect(DialVariant.resolve(dayNight: indicator, isDaytime: phase) == expected,
                        "\(indicator), \(String(describing: phase))")
            }
        }
    }

    @Test func classic00IsLightByDayAndDarkByNight() {
        let design = ClassicDesign(style: .light)
        #expect(!isDark(design.theme(variant: .day)))
        #expect(isDark(design.theme(variant: .night)))
    }

    @Test func classic01IsAlwaysDark() {
        let design = ClassicDesign(style: .dark)
        #expect(isDark(design.theme(variant: .day)))
        #expect(isDark(design.theme(variant: .night)))
    }

    @Test func theSecondHandFollowsTheThemeOfTheVariant() {
        let light = ClassicDesign(style: .light)
        #expect(light.secondHandColor(variant: .day) == ClassicLook.light.secondHand)
        #expect(light.secondHandColor(variant: .night) == ClassicLook.dark.secondHand)
        let dark = ClassicDesign(style: .dark)
        #expect(dark.secondHandColor(variant: .day) == ClassicLook.dark.secondHand)
        #expect(dark.secondHandColor(variant: .night) == ClassicLook.dark.secondHand)
    }

    @Test func classicDesignsOfNormalHoursKeepTheirSecondHandAndDateWindows() {
        let designs = DialDesignCatalog.designs.filter {
            $0.familyID == DialFamily.classic && $0.capabilities.timeTypes.contains(.legal)
        }
        #expect(designs.map { $0.id } == ["classic00", "classic01"])
        for design in designs {
            #expect(design.capabilities.hasSecondHand, "\(design.id)")
            #expect(design.capabilities.hasDateWindows, "\(design.id)")
        }
    }
}
