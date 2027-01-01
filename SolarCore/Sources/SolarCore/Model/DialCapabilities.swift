//
//  DialCapabilities.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 31.12.2026.
//

/// Ce qu’un design sait faire. Données pures : le catalogue de designs (côté app) en donne une par design,
/// et les règles de l’interface (design gardé ou remplacé quand le type d’heure change, choix « Background »
/// de l’indicateur jour/nuit) s’y appuient sans rien savoir du dessin.
public struct DialCapabilities: Sendable, Equatable {
    /// Les types d’heure que le design sait afficher.
    public let timeTypes: Set<TimeType>
    /// Les tours de cadran (12 h, 24 h) que le design sait dessiner.
    public let cycles: Set<CycleHours>
    /// Le design a une variante nuit, affichée avec l’indicateur « Background » quand c’est la nuit.
    /// Sans elle, le design reste sur sa variante de jour, sans aucune modification.
    public let hasNightVariant: Bool
    /// Le design dessine une trotteuse (cadran légal). Sans elle, les réglages de trotteuse n’ont pas lieu d’être.
    public let hasSecondHand: Bool
    /// Le design dessine les fenêtres du quantième et du jour de la semaine.
    public let hasDateWindows: Bool
    /// Le design sait montrer les secondes en chiffres (sur le cadran légal) : le réglage « Seconds » propose alors « Numeric »,
    /// en plus de la trotteuse.
    public let hasNumericSeconds: Bool
    /// Le jour de la semaine suit la date : affiché dès que la date l’est, sans réglage « Weekday » (Sextant, comme la montre
    /// d’origine). Faux : le jour est une option, comme sur Classic.
    public let weekdayFollowsDate: Bool

    /// Par défaut : tous les types d’heure et les deux tours, sans variante nuit, avec trotteuse et fenêtres de date.
    public init(timeTypes: Set<TimeType> = Set(TimeType.allCases),
                cycles: Set<CycleHours> = Set(CycleHours.allCases),
                hasNightVariant: Bool = false,
                hasSecondHand: Bool = true,
                hasDateWindows: Bool = true,
                hasNumericSeconds: Bool = false,
                weekdayFollowsDate: Bool = false) {
        self.timeTypes = timeTypes
        self.cycles = cycles
        self.hasNightVariant = hasNightVariant
        self.hasSecondHand = hasSecondHand
        self.hasDateWindows = hasDateWindows
        self.hasNumericSeconds = hasNumericSeconds
        self.weekdayFollowsDate = weekdayFollowsDate
    }

    /// Vrai si le design sait afficher ce type d’heure sur ce tour de cadran.
    public func supports(_ timeType: TimeType, cycleHours: CycleHours) -> Bool {
        timeTypes.contains(timeType) && cycles.contains(cycleHours)
    }
}
