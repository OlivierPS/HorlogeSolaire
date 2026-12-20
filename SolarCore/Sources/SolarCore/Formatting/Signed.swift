//
//  Signed.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func signed(_ seconds: Double) -> String {
    let s = Int(abs(seconds).rounded(.toNearestOrAwayFromZero))
    let sign = seconds < 0 ? "\u{2212}" : "+"
    return "\(sign)\(s / 60) min " + String(format: "%02d", s % 60) + " s"
}
