//
//  Hms.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func hms(_ sec: Double) -> String {
    let s = Int(floor(floorMod(sec, 86_400)))
    return String(format: "%02d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
}
