//
//  EnabledDials.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


//
//  EnabledDials.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import Foundation
import SolarCore

/// Cadrans activés ou non. On mémorise les cadrans désactivés (liste séparée par des virgules) :
/// un cadran ajouté plus tard est actif d’office. Au moins un cadran reste toujours actif.
enum EnabledDials {
    static let key = "dials.disabled"

    static func parse(_ raw: String) -> Set<TimeType> {
        let set = Set(raw.split(separator: ",").compactMap { TimeType(rawValue: String($0)) })
        return set.count < TimeType.allCases.count ? set : []
    }

    static func encode(_ set: Set<TimeType>) -> String {
        TimeType.allCases.filter { set.contains($0) }.map(\.rawValue).joined(separator: ",")
    }

    static func disabled() -> Set<TimeType> {
        parse(UserDefaults.standard.string(forKey: key) ?? "")
    }

    static func isEnabled(_ dial: TimeType) -> Bool { !disabled().contains(dial) }

    static var enabledCount: Int { TimeType.allCases.count - disabled().count }

    /// Cadran actif suivant (dans l’ordre habituel), en sautant les cadrans désactivés.
    static func next(after dial: TimeType) -> TimeType { step(from: dial, by: 1) }

    /// Cadran actif précédent.
    static func previous(before dial: TimeType) -> TimeType { step(from: dial, by: -1) }

    private static func step(from dial: TimeType, by direction: Int) -> TimeType {
        let all = TimeType.allCases
        let off = disabled()
        guard var index = all.firstIndex(of: dial) else { return dial }
        for _ in all.indices {
            index = (index + direction + all.count) % all.count
            if !off.contains(all[index]) { return all[index] }
        }
        return dial
    }
}
