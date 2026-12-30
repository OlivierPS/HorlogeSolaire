//
//  ClockSlot+Place.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation

extension ClockSlot {
    /// Le lieu que le slot affiche au repos : le sien (`place`), sinon la Home location. Une exploration (lieu
    /// temporaire, jamais enregistré) passe par-dessus, côté app. Quand la Home location change, un slot sans
    /// lieu propre la suit ; un slot qui a son lieu ne la suit pas.
    public func resolvedPlace(home: PlaceRecord) -> PlaceRecord {
        place ?? home
    }
}
