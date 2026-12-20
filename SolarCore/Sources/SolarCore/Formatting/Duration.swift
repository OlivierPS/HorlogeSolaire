//
//  Duration.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func duration(_ min: Double) -> String {
    let t = Int(min.rounded(.toNearestOrAwayFromZero))
    return "\(t / 60) h " + String(format: "%02d", t % 60) + " min"
}
