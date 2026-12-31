//
//  TimeType.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

public enum TimeType: String, Sendable, CaseIterable {
    case trueSolar
    case meanSolar
    case latin
    case legal

    public var style: DialStyle {
        self == .latin ? .latinIndex : .solar
    }

    public var solarMode: SolarMode {
        self == .meanSolar ? .meanTime : .trueTime
    }

    public var usesLegalTime: Bool {
        self == .legal
    }

    public var next: TimeType {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }

    public var previous: TimeType {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + all.count - 1) % all.count]
    }
}
