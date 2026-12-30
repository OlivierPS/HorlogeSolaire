//
//  ExplorationDetails.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation

/// Les valeurs du panneau « détails » de l’exploration, toutes en heure légale du lieu affiché, quel que soit
/// le type d’heure du slot : le midi solaire, l’écart entre l’heure vraie et l’heure légale, la hauteur du Soleil,
/// puis le lever, le coucher, la durée du jour et de la nuit et celle des heures latines.
///
/// Elles viennent de `TimeDetails` (l’instant affiché) et de `DayEvents` (les repères du jour civil, déjà en heure
/// légale : le panneau donne ainsi les mêmes minutes que les presets d’heures d’Explore). Rien ne se calcule ici.
public struct ExplorationDetails: Equatable, Sendable {
    /// Le Soleil du jour, selon la latitude et la saison.
    public enum Daylight: Equatable, Sendable {
        /// Pas de latitude.
        case unknown
        /// Le Soleil ne se lève pas ce jour-là.
        case noSunrise
        /// Le Soleil ne se couche pas ce jour-là.
        case polarDay
        /// Lever et coucher en heure légale (minutes depuis 00:00). La durée du jour est leur différence, pour
        /// que les trois valeurs affichées restent cohérentes ; celle de la nuit complète les 24 h.
        case regular(sunriseMinutes: Int, sunsetMinutes: Int, dayMinutes: Int, nightMinutes: Int,
                     latinDayMinutes: Int, latinNightMinutes: Int)
    }

    /// Midi solaire en heure légale (minutes depuis 00:00, de 0 à 1439).
    public let solarNoonMinutes: Int
    /// Heure vraie moins heure légale, en secondes.
    public let trueMinusLegalSeconds: Int
    public let altitudeDeg: Double?
    public let daylight: Daylight

    public static func make(details: TimeDetails, events: DayEvents) -> ExplorationDetails {
        let daylight: Daylight
        switch details.sun {
        case .unknown:
            daylight = .unknown
        case .noSunrise:
            daylight = .noSunrise
        case .polarDay:
            daylight = .polarDay
        case let .regular(_, _, _, latinDay, latinNight):
            if let sunrise = events.sunriseMinutes, let sunset = events.sunsetMinutes {
                let day = (((sunset - sunrise) % 1440) + 1440) % 1440
                daylight = .regular(sunriseMinutes: sunrise, sunsetMinutes: sunset,
                                    dayMinutes: day, nightMinutes: 1440 - day,
                                    latinDayMinutes: latinDay, latinNightMinutes: latinNight)
            } else {
                daylight = .unknown
            }
        }
        return ExplorationDetails(solarNoonMinutes: events.solarNoonMinutes,
                                  trueMinusLegalSeconds: details.trueMinusCivilSeconds,
                                  altitudeDeg: details.altitudeDeg, daylight: daylight)
    }
}
