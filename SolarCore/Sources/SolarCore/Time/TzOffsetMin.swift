//
//  TzOffsetMin.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func tzOffsetMin(_ date: Date, _ timeZone: TimeZone) -> Double {
    Double(timeZone.secondsFromGMT(for: date)) / 60
}
