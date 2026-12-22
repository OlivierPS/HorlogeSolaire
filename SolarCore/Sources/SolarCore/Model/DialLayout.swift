//
//  DialLayout.swift
//  SolarCore
//

import Foundation

/// Durée d’un tour de cadran : 12 h (deux tours par jour) ou 24 h (un tour).
public enum CycleHours: Int, Sendable, CaseIterable {
    case twelve = 12
    case twentyFour = 24
}

/// Position, sur le cadran, de l’origine de l’échelle :
/// 12 h du cadran solaire de 12 h, 00:00 du solaire de 24 h, heure latine 0 (lever) des cadrans latins.
public enum ZeroPosition: String, Sendable, CaseIterable {
    case top
    case right
    case bottom
    case left

    /// Angle en degrés, 0 = haut, sens horaire.
    public var degrees: Double {
        switch self {
        case .top: 0
        case .right: 90
        case .bottom: 180
        case .left: 270
        }
    }
}
