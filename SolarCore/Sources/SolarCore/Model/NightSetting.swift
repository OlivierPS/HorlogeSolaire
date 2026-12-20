//
//  NightSetting.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


public enum NightSetting: String, Sendable, CaseIterable {
    case civil
    case nautical
    case astro

    public var thresholdDeg: Double {
        switch self {
        case .civil: -6
        case .nautical: -12
        case .astro: -18
        }
    }
}
