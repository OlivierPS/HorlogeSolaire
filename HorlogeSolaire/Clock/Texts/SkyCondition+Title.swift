//
//  SkyCondition+Title.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import SolarCore

extension SkyCondition {
    var title: LocalizedStringResource {
        switch self {
        case .night: "Night"
        case .astronomicalDawn: "Astronomical dawn"
        case .nauticalDawn: "Nautical dawn"
        case .civilDawn: "Civil dawn"
        case .goldenHourMorning, .goldenHourEvening: "Golden hour"
        case .day: "Day"
        case .solarNoon: "Solar noon"
        case .civilDusk: "Civil dusk"
        case .nauticalDusk: "Nautical dusk"
        case .astronomicalDusk: "Astronomical dusk"
        }
    }
}
