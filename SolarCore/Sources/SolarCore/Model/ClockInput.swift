//
//  ClockInput.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public struct ClockInput: Sendable {
    public var instant: Date
    public var longitudeDeg: Double
    public var latitudeDeg: Double?
    public var timeZone: TimeZone
    public var night: NightSetting
    public var style: DialStyle
    public var solarMode: SolarMode
    /// Cadran solaire affichant l'heure légale du fuseau (heure d'été comprise).
    public var usesLegalTime: Bool
    /// Durée d'un tour de cadran. En 24 h, une seule aiguille, sauf `minuteHand` (solaire).
    public var cycleHours: CycleHours
    /// Position de l'origine de l'échelle. Nil : la position habituelle (voir `resolvedZeroPosition`).
    public var zeroPosition: ZeroPosition?
    /// Seconde aiguille (minutes) sur un cadran solaire de 24 h.
    public var minuteHand: Bool

    public init(instant: Date, longitudeDeg: Double, latitudeDeg: Double?, timeZone: TimeZone,
                night: NightSetting = .civil, style: DialStyle = .solar,
                solarMode: SolarMode = .trueTime, usesLegalTime: Bool = false,
                cycleHours: CycleHours = .twelve, zeroPosition: ZeroPosition? = nil,
                minuteHand: Bool = false) {
        self.instant = instant
        self.longitudeDeg = longitudeDeg
        self.latitudeDeg = latitudeDeg
        self.timeZone = timeZone
        self.night = night
        self.style = style
        self.solarMode = solarMode
        self.usesLegalTime = usesLegalTime
        self.cycleHours = cycleHours
        self.zeroPosition = zeroPosition
        self.minuteHand = minuteHand
    }

    /// Position effective de l'origine de l'échelle. Par défaut : 12 h en haut (solaire de 12 h),
    /// 00:00 en bas (solaire de 24 h, midi en haut), lever en haut (latin de 12 h),
    /// lever à gauche (latin de 24 h, midi en haut).
    public var resolvedZeroPosition: ZeroPosition {
        if let zeroPosition { return zeroPosition }
        if style == .solar { return cycleHours == .twentyFour ? .bottom : .top }
        return cycleHours == .twentyFour ? .left : .top
    }
}
