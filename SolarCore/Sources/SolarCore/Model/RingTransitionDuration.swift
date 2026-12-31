//
//  RingTransitionDuration.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

/// Durée de la transition d’apparition et de disparition de l’anneau (mode « Near twilight »),
/// en minutes. Aujourd’hui, la transition est un fondu d’opacité (voir `SkyRingOpacity`).
/// `off` : pas de transition, l’anneau n’est visible que pendant la zone de transition elle-même.
public enum RingTransitionDuration: Int, Sendable, Codable, CaseIterable, Equatable {
    case off = 0
    case tenMinutes = 10
    case twentyMinutes = 20
    case thirtyMinutes = 30
    case sixtyMinutes = 60

    public var minutes: Double { Double(rawValue) }
}
