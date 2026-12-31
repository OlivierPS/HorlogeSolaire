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
    /// Le nom du type d’heure, en abrégé (« Solar », « Mean solar », « Latin », « Legal »).
    let timeType: String
    /// Vrai si le lieu affiché est Home : il est alors omis de la forme compacte.
    var placeIsHome = false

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

    /// La forme compacte (balayage, option « Slot title ») : le nom saisi s’il y en a un, sinon le lieu (sauf Home)
    /// et le type d’heure. Sans `withPlace`, le lieu est omis, comme dans `parts(withPlace:)`.
    func compactParts(withPlace: Bool = true) -> [String] {
        if let name { return [name] }
        var result: [String] = []
        if withPlace, !placeIsHome, let place { result.append(place) }
        result.append(timeType)
        return result
    }
}

extension ClockSlot {
    /// La ligne d’identité du slot, pour le lieu affiché `placeName` (`isHome` : ce lieu est Home).
    func summary(placeName: String, isHome: Bool = false) -> SlotSummary {
        SlotSummary(name: name, place: placeName.isEmpty ? nil : placeName,
                    timeType: String(localized: timeType.shortTitle), placeIsHome: isHome)
    }

    /// Le même résumé pour VoiceOver : des virgules, donc des pauses, entre les éléments. Il garde le lieu et le
    /// nom complet du type d’heure (seul l’affichage est abrégé).
    func spokenSummary(placeName: String) -> String {
        SlotSummary(name: name, place: placeName.isEmpty ? nil : placeName,
                    timeType: String(localized: timeType.defaultTitle)).parts().joined(separator: ", ")
    }
}
