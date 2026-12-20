//
//  SunPosition.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public struct SunPosition: Sendable, Equatable {
    public let lambdaDeg: Double
    public let declRad: Double
    public let eotMinutes: Double

    public init(lambdaDeg: Double, declRad: Double, eotMinutes: Double) {
        self.lambdaDeg = lambdaDeg
        self.declRad = declRad
        self.eotMinutes = eotMinutes
    }

    public var declDeg: Double { declRad / (Double.pi / 180) }
}
