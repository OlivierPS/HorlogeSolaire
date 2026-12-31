//
//  ExplorationPresets+Title.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import Foundation
import SolarCore

extension Season {
    var title: LocalizedStringResource {
        switch self {
        case .marchEquinox: "March equinox"
        case .juneSolstice: "June solstice"
        case .septemberEquinox: "September equinox"
        case .decemberSolstice: "December solstice"
        }
    }
}

extension EotPointKind {
    var title: LocalizedStringResource {
        switch self {
        case .zero: "Zero"
        case .inflection: "Inflection"
        case .globalMax: "Global maximum"
        case .globalMin: "Global minimum"
        case .localMax: "Local maximum"
        case .localMin: "Local minimum"
        }
    }
}
