//
//  ClockSlot+Title.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import SolarCore

extension TimeType {
    /// Nom localisé du type d’heure : le nom d’un slot qui n’en a pas reçu.
    var defaultTitle: LocalizedStringResource {
        switch self {
        case .trueSolar: "True solar time"
        case .meanSolar: "Mean solar time"
        case .latin: "Latin hours"
        case .legal: "Legal time"
        }
    }
}

extension ClockSlot {
    /// Nom affiché et annoncé par VoiceOver : le nom saisi, sinon le nom localisé du type d’heure.
    var displayTitle: String {
        name ?? String(localized: timeType.defaultTitle)
    }
}
