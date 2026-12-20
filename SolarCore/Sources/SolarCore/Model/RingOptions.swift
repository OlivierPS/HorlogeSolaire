//
//  RingOptions.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


public struct RingOptions: Sendable, Equatable {
    public var showGoldenHour: Bool
    public var showNight: Bool

    /// Les valeurs par défaut reproduisent le prototype (tout est affiché).
    public init(showGoldenHour: Bool = true, showNight: Bool = true) {
        self.showGoldenHour = showGoldenHour
        self.showNight = showNight
    }
}
