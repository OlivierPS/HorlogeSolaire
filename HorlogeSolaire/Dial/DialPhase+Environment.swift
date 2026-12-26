//
//  DialPhase+Environment.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import SwiftUI
import SolarCore

private struct DialPhaseKey: EnvironmentKey {
    static let defaultValue: DialPhase? = nil
}

extension EnvironmentValues {
    /// Version du cadran à afficher, jour ou nuit, selon « Night starts at ».
    /// Nil : le cadran suit le lever et le coucher du Soleil (`ClockState.isDaytime`).
    var dialPhase: DialPhase? {
        get { self[DialPhaseKey.self] }
        set { self[DialPhaseKey.self] = newValue }
    }
}
