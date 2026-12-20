//
//  DialKind.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

public enum DialKind: String, Sendable, CaseIterable {
    case trueSolar
    case meanSolar
    case latinIndexZeroBottom
    case latinIndexZeroTop
    case latinTwoHandsZeroBottom
    case latinTwoHandsZeroTop
    case legal

    public var style: DialStyle {
        switch self {
        case .trueSolar, .meanSolar, .legal: .solar
        case .latinIndexZeroBottom, .latinIndexZeroTop: .latinIndex
        case .latinTwoHandsZeroBottom, .latinTwoHandsZeroTop: .latinTwoHands
        }
    }

    public var solarMode: SolarMode {
        self == .meanSolar ? .meanTime : .trueTime
    }

    public var usesLegalTime: Bool {
        self == .legal
    }

    public var latinNoon: LatinNoon {
        switch self {
        case .latinIndexZeroBottom, .latinTwoHandsZeroBottom: .top
        default: .bottom
        }
    }

    public var next: DialKind {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }

    public var previous: DialKind {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + all.count - 1) % all.count]
    }
}

extension ClockInput {
    public init(instant: Date, longitudeDeg: Double, latitudeDeg: Double?, timeZone: TimeZone,
                night: NightSetting = .civil, dial: DialKind) {
        self.init(instant: instant, longitudeDeg: longitudeDeg, latitudeDeg: latitudeDeg,
                  timeZone: timeZone, night: night, style: dial.style,
                  solarMode: dial.solarMode, latinNoon: dial.latinNoon,
                  usesLegalTime: dial.usesLegalTime)
    }
}
