//
//  Palette+Zones.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

nonisolated extension Palette {
    static func zoneColor(_ zone: SkyZone) -> Color {
        switch zone {
        case .night: zoneNight
        case .astro: zoneAstronomical
        case .naut: zoneNautical
        case .civil: zoneCivil
        case .gold: zoneGold
        case .day: Color.clear
        }
    }

    /// Les index posés sur or ou civil sont sombres ; sur les autres zones ils sont clairs.
    static func isLightZone(_ zone: SkyZone) -> Bool {
        zone == .gold || zone == .civil
    }
}
