//
//  ClockSlot+Summary.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import SolarCore

/// Les éléments de la ligne d’identité d’un slot (voir `TitleLabel`).
struct SlotSummary: Equatable {
    /// Le nom saisi, s’il y en a un. Sans nom, le type d’heure en tient lieu : il n’est pas répété.
    let name: String?
    /// Le lieu affiché (celui du slot, ou le lieu exploré), s’il a un nom.
    let place: String?
    /// Le nom du type d’heure.
    let timeType: String

    /// Les éléments dans l’ordre : nom, lieu, type d’heure. Sans `withPlace`, le lieu est omis : c’est par là que la
    /// ligne se raccourcit d’abord, car le lieu est aussi affiché sous l’horloge, alors que le type d’heure est ce
    /// qu’on perd le plus facilement de vue.
    func parts(withPlace: Bool = true) -> [String] {
        var result: [String] = []
        if let name { result.append(name) }
        if withPlace, let place { result.append(place) }
        result.append(timeType)
        return result
    }
}

extension ClockSlot {
    /// La ligne d’identité du slot, pour le lieu affiché `placeName`.
    func summary(placeName: String) -> SlotSummary {
        SlotSummary(name: name, place: placeName.isEmpty ? nil : placeName,
                    timeType: String(localized: timeType.defaultTitle))
    }

    /// Le même résumé pour VoiceOver : des virgules, donc des pauses, entre les éléments. Il garde le lieu.
    func spokenSummary(placeName: String) -> String {
        summary(placeName: placeName).parts().joined(separator: ", ")
    }
}
