//
//  ExploreSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Onglet Explore : le lieu et le temps explorés. Rien n’y est enregistré dans le slot : l’exploration
/// est temporaire (voir `ClockScreen`).
struct ExploreSettings: View {
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?
    @Binding var timeExploration: TimeExploration?
    let timeZone: TimeZone

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsSectionTitle("Place")
            PlaceSettings(memory: $memory, exploration: $exploration)
            Divider()
                .overlay(Palette.rule)
            SettingsSectionTitle("Time")
            TimeSettings(timeExploration: $timeExploration, timeZone: timeZone)
        }
    }
}
