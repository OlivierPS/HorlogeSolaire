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
    public var latinNoon: LatinNoon
    /// Cadran solaire affichant l'heure légale du fuseau (heure d'été comprise).
    public var usesLegalTime: Bool
    /// Durée d'un tour de cadran. En 24 h, il n'y a qu'une aiguille.
    public var cycleHours: CycleHours
    /// Position de l'origine de l'échelle. Nil : la position habituelle du cadran (voir `resolvedZeroPosition`).
    public var zeroPosition: ZeroPosition?

    public init(instant: Date, longitudeDeg: Double, latitudeDeg: Double?, timeZone: TimeZone,
                night: NightSetting = .civil, style: DialStyle = .solar,
                solarMode: SolarMode = .trueTime, latinNoon: LatinNoon = .bottom,
                usesLegalTime: Bool = false,
                cycleHours: CycleHours = .twelve, zeroPosition: ZeroPosition? = nil) {
        self.instant = instant
        self.longitudeDeg = longitudeDeg
        self.latitudeDeg = latitudeDeg
        self.timeZone = timeZone
        self.night = night
        self.style = style
        self.solarMode = solarMode
        self.latinNoon = latinNoon
        self.usesLegalTime = usesLegalTime
        self.cycleHours = cycleHours
        self.zeroPosition = zeroPosition
    }

    /// Position effective de l'origine de l'échelle.
    /// Par défaut : 12 h en haut (solaire de 12 h), 00:00 en bas (solaire de 24 h, midi en haut),
    /// lever en haut ou en bas selon `latinNoon` (latin de 12 h), lever à gauche (latin de 24 h, midi en haut).
    public var resolvedZeroPosition: ZeroPosition {
        if let zeroPosition { return zeroPosition }
        if style == .solar { return cycleHours == .twentyFour ? .bottom : .top }
        if cycleHours == .twentyFour { return .left }
        return latinNoon == .top ? .bottom : .top
    }
}
