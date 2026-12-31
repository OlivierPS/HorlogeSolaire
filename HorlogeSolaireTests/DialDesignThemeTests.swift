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

/// Quel thème chaque design choisit, selon l’indicateur jour/nuit et la phase du jour.
@MainActor
struct DialDesignThemeTests {
    private static let indicators: [DayNightStyle] = [.symbol, .background]
    private static let phases: [Bool?] = [true, false, nil]

    private func isDark(_ theme: DialTheme) -> Bool { theme.tickHour == DialTheme.dark.tickHour }

    @Test func theTwoThemesAreDistinguishable() {
        #expect(DialTheme.light.tickHour != DialTheme.dark.tickHour)
    }

    @Test func classic00IsLightExceptAtNightWithTheBackgroundIndicator() {
        let design = DialDesignCatalog.design(id: "classic00")
        for indicator in Self.indicators {
            for phase in Self.phases {
                let theme = design.theme(dayNight: indicator, isDaytime: phase)
                let expectsDark = indicator == .background && phase == false
                #expect(isDark(theme) == expectsDark, "\(indicator), \(String(describing: phase))")
            }
        }
    }

    @Test func classic01IsAlwaysDark() {
        let design = DialDesignCatalog.design(id: "classic01")
        for indicator in Self.indicators {
            for phase in Self.phases {
                let theme = design.theme(dayNight: indicator, isDaytime: phase)
                #expect(isDark(theme), "\(indicator), \(String(describing: phase))")
            }
        }
    }
}
