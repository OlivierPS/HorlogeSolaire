//
//  ClockSlot+Summary.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import SolarCore

extension ClockSlot {
    /// Les éléments de la ligne d’identité du slot, dans l’ordre : son nom s’il en porte un (sans nom, c’est le type
    /// d’heure qui en tient lieu : il n’est pas répété), le lieu affiché (celui du slot, ou le lieu exploré), puis le
    /// type d’heure. Un lieu sans nom est omis.
    func summaryParts(placeName: String) -> [String] {
        var parts: [String] = []
        if let name { parts.append(name) }
        if !placeName.isEmpty { parts.append(placeName) }
        parts.append(String(localized: timeType.defaultTitle))
        return parts
    }

    /// Le même résumé pour VoiceOver : des virgules, donc des pauses, entre les éléments.
    func spokenSummary(placeName: String) -> String {
        summaryParts(placeName: placeName).joined(separator: ", ")
    }
}
