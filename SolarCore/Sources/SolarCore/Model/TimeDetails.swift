//
//  TimeDetails.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


/// Échelle de temps dans laquelle sont exprimés le lever et le coucher.
public enum TimeReference: String, Sendable {
    case trueSolar
    case meanSolar
    case civil
}

public enum SunSchedule: Sendable, Equatable {
    /// Pas de latitude.
    case unknown
    case noSunrise
    case polarDay
    /// Minutes depuis minuit dans l'échelle `reference`, arrondies à la minute.
    case regular(sunriseMin: Int, sunsetMin: Int, lengthMin: Int, latinDayMin: Int, latinNightMin: Int)
}

/// Valeurs du panneau de détails, arrondies de façon cohérente :
/// vrai − civil = (moyen − civil) + équation du temps, et heure vraie = heure civile + vrai − civil.
public struct TimeDetails: Sendable, Equatable {
    public let civilSeconds: Int
    public let meanMinusCivilSeconds: Int
    public let equationOfTimeSeconds: Int
    public let trueMinusCivilSeconds: Int
    public let trueSolarSeconds: Int
    public let altitudeDeg: Double?
    public let reference: TimeReference
    public let sun: SunSchedule
}
