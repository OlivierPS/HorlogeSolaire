//
//  FmtTau12.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func fmtTau12(_ tau: Double) -> String {
    let c = min(2399, Int(floor(floorMod(tau, 24) * 100 + 1e-6)))
    let c12 = c % 1200
    let suffix = c >= 1200 ? " noctis" : " diei"
    return String(format: "%02d.%02d", c12 / 100, c12 % 100) + suffix
}
