//
//  DialDisplay+Place.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import SolarCore

extension DialDisplay {
    /// Active l’option « Place » d’un slot, et renvoie ses indications. Appelée quand le slot reçoit un lieu propre
    /// (« Use for this slot ») : un slot qui n’affiche pas son lieu serait trompeur. Rien n’est écrit si l’option est
    /// déjà active (y compris par défaut, avant tout réglage) ; l’utilisateur reste libre de l’éteindre ensuite.
    @discardableResult
    static func enablePlace(for slot: ClockSlot, defaults: UserDefaults = .standard) -> DialDisplay {
        var options = stored(for: slot, defaults: defaults)
        guard !options.contains(.place) else { return options }
        options.insert(.place)
        defaults.set(options.rawValue, forKey: key(for: slot))
        return options
    }
}
