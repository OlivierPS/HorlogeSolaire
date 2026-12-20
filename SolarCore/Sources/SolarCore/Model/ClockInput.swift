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

    public init(instant: Date, longitudeDeg: Double, latitudeDeg: Double?, timeZone: TimeZone,
                night: NightSetting = .civil, style: DialStyle = .solar,
                solarMode: SolarMode = .trueTime, latinNoon: LatinNoon = .bottom,
                usesLegalTime: Bool = false) {
        self.instant = instant
        self.longitudeDeg = longitudeDeg
        self.latitudeDeg = latitudeDeg
        self.timeZone = timeZone
        self.night = night
        self.style = style
        self.solarMode = solarMode
        self.latinNoon = latinNoon
        self.usesLegalTime = usesLegalTime
    }
}
