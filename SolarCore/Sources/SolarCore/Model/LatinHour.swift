//
//  LatinHour.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


public enum LatinPeriod: String, Sendable {
    case diei
    case noctis
}

public struct LatinHour: Sendable, Equatable {
    public let index: Int
    public let name: String
    public let period: LatinPeriod
    public let lengthMin: Double
}
