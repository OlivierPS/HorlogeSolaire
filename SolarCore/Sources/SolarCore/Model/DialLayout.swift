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
    /// Latin de 12 h seulement : l’heure 0 est en bas tant que le Soleil est levé, en haut tant qu’il est couché.
    /// Midi reste ainsi en haut et minuit en bas, comme sur un cadran solaire de 24 h ; le cadran se retourne
    /// au lever et au coucher.
    case switching

    /// Angle en degrés, 0 = haut, sens horaire. Pour `switching`, la valeur de jour (en bas) :
    /// l’angle effectif, qui dépend de l’heure, est `ClockState.originDeg`.
    public var degrees: Double {
        switch self {
        case .top: 0
        case .right: 90
        case .bottom: 180
        case .left: 270
        case .switching: 180
        }
    }
}
