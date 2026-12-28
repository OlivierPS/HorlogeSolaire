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

extension ClockInput {
    /// Entrée du calcul pour un type d’heure. Sans `layout`, la mise en page est celle d’origine : 12 h, 12 en haut pour les solaires,
    /// heure latine 0 en bas pour le latin.
    public init(instant: Date, longitudeDeg: Double, latitudeDeg: Double?, timeZone: TimeZone,
                timeType: TimeType, layout: DialLayout = DialLayout()) {
        let zero: ZeroPosition?
        if timeType == .latin {
            zero = layout.cycleHours == .twentyFour ? nil : (layout.zeroPosition ?? .bottom)
        } else {
            // « Switching » n’existe que pour le latin de 12 h.
            zero = layout.zeroPosition == .switching ? nil : layout.zeroPosition
        }
        self.init(instant: instant, longitudeDeg: longitudeDeg, latitudeDeg: latitudeDeg,
                  timeZone: timeZone, style: timeType.style,
                  solarMode: timeType.solarMode, usesLegalTime: timeType.usesLegalTime,
                  cycleHours: layout.cycleHours, zeroPosition: zero,
                  minuteHand: layout.minuteHand && timeType.style == .solar)
    }
}
extension TimeType {
    /// Le zéro est un réglage seulement pour le latin de 12 h (lever en haut ou en bas)
    /// et pour les solaires de 24 h (00:00 en haut ou en bas). Ailleurs, il est imposé.
    public func allowsZeroPositionChoice(cycleHours: CycleHours) -> Bool {
        (self == .latin) == (cycleHours == .twelve)
    }
}
extension TimeType {
    /// Le nombre d’aiguilles est un réglage seulement pour les solaires de 24 h (une aiguille, ou deux).
    /// Le latin n’a qu’un index, et un solaire de 12 h a toujours deux aiguilles.
    public func allowsTwoHandsChoice(cycleHours: CycleHours) -> Bool {
        self != .latin && cycleHours == .twentyFour
    }
}
