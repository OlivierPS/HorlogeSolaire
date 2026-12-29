//
//  DayEvents.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation

/// Les repères solaires d’une journée, exprimés en heure légale du lieu (minutes depuis 00:00, de 0 à 1439).
/// Sert aux préréglages d’heure d’Explore > Time : l’heure légale est celle que saisit l’utilisateur.
///
/// Chaque repère est ramené dans la journée civile choisie, par un simple modulo de 24 h : le jour ne change jamais.
/// Selon la longitude par rapport au méridien du fuseau, le minuit solaire tombe donc peu après 00:00
/// ou peu avant 24:00. Les repères se calculent à partir de l’état du Soleil à midi légal du jour choisi :
/// l’écart avec le lever et le coucher reste sous la minute aux latitudes habituelles. Deux jours par an
/// (changement d’heure), le minuit solaire peut être décalé d’une heure.
public struct DayEvents: Equatable, Sendable {
    public let solarMidnightMinutes: Int
    /// Nil sans latitude, ou quand le Soleil ne se lève pas ou ne se couche pas ce jour-là.
    public let sunriseMinutes: Int?
    public let solarNoonMinutes: Int
    /// Nil sans latitude, ou quand le Soleil ne se lève pas ou ne se couche pas ce jour-là.
    public let sunsetMinutes: Int?

    /// Les repères d’un jour civil (année, mois, jour dans le fuseau du lieu). Nil si le lieu est invalide.
    public static func make(year: Int, month: Int, day: Int, place: PlaceRecord) -> DayEvents? {
        guard place.isValid, let zone = place.timeZone else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        guard let noon = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) else {
            return nil
        }
        let input = ClockInput(instant: noon, longitudeDeg: place.longitudeDeg,
                               latitudeDeg: place.latitudeDeg, timeZone: zone, timeType: .legal)
        let state = ClockCalculator.state(for: input)
        // Heure vraie moins heure légale, en minutes. Avec le type « legal », lever et coucher sont déjà en heure légale.
        let trueMinusCivil = state.trueMinusCivilSec / 60
        return DayEvents(solarMidnightMinutes: minuteOfDay(-trueMinusCivil),
                         sunriseMinutes: state.sunriseMin.map(minuteOfDay),
                         solarNoonMinutes: minuteOfDay(720 - trueMinusCivil),
                         sunsetMinutes: state.sunsetMin.map(minuteOfDay))
    }

    /// Arrondi à la minute (comme le panneau Details), ramené dans [0, 1440).
    private static func minuteOfDay(_ minutes: Double) -> Int {
        Int(modulo(minutes.rounded(), 1440))
    }
}
