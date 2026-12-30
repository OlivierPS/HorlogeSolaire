//
//  ClockSlot+Subtitle.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import SolarCore

extension ClockSlot {
    /// Le texte sous le nom d’un slot dans la liste de gestion : son type d’heure s’il porte un nom saisi (sinon le
    /// nom est déjà le type), et son lieu s’il a le sien (un slot qui suit Home n’en montre pas). Nil s’il n’y a rien
    /// à ajouter.
    var managementSubtitle: String? {
        var parts: [String] = []
        if name != nil { parts.append(String(localized: timeType.defaultTitle)) }
        if let place { parts.append(place.label) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
