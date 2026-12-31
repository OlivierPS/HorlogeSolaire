//
//  RingVisibility.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

/// Quand l’anneau du ciel est affiché (réglage « Show ring »).
public enum RingVisibility: String, Sendable, Codable, CaseIterable, Equatable {
    case never
    case nearTwilight
    case always
}
