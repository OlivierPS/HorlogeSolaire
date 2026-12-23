//
//  TickMetrics.swift
//  HorlogeSolaire
//

import Foundation

/// Quels chiffres d’un cadran de 24 h sont agrandis.
nonisolated enum NumeralEmphasis: Equatable {
    /// Tous les chiffres à la même taille.
    case none
    /// 0 (24), 3, 6, 9, 12, 15, 18, 21.
    case everyThreeHours
    /// Heures paires : elles tombent sur les repères de 5 minutes de la piste des minutes.
    case evenHours

    func isMajor(hour: Int) -> Bool {
        switch self {
        case .none: false
        case .everyThreeHours: hour % 3 == 0
        case .evenHours: hour % 2 == 0
        }
    }
}

/// Réglages de dessin des graduations et des chiffres, en unités du cadran (repère de 400).
/// Valeurs à ajuster visuellement avec les aperçus de `DialView+Previews24.swift`.
nonisolated struct TickMetrics: Equatable {
    /// Largeur des repères d’heure d’un cadran de 12 h.
    var hourWidth12 = 4.0
    /// Largeur des repères d’heure d’un cadran de 24 h à une aiguille.
    var hourWidth24 = 2.5
    /// Largeur des repères de 5 minutes d’un cadran de 24 h à deux aiguilles (piste des minutes).
    var fiveMinuteWidth = 3.0
    /// Largeur des graduations intermédiaires.
    var minuteWidth = 1.2
    /// Filets de 166 et de 180 de rayon qui encadrent l’anneau et les graduations, sur les cadrans de 24 h.
    var showsRulesOn24Hour = false
    /// Chiffres agrandis sur un cadran solaire de 24 h à une aiguille.
    var oneHandNumerals: NumeralEmphasis = .everyThreeHours
    /// Chiffres agrandis sur un cadran solaire de 24 h à deux aiguilles.
    var twoHandsNumerals: NumeralEmphasis = .evenHours

    static let standard = TickMetrics()
}
