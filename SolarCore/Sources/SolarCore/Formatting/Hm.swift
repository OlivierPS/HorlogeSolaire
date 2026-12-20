//
//  Hm.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func hm(_ min: Double) -> String {
    let m = Int(floor(floorMod(min, 1440)))
    return String(format: "%02d:%02d", m / 60, m % 60)
}
