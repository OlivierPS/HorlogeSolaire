//
//  TickMetrics.swift
//  HorlogeSolaire
//

import Foundation

/// Réglages de dessin des graduations, en unités du cadran (repère de 400).
/// Valeurs à ajuster visuellement avec l’aperçu « Tick width, 24 h » de `DialView+Previews24.swift`.
nonisolated struct TickMetrics: Equatable {
    /// Largeur des repères d’heure d’un cadran de 12 h.
    var hourWidth12 = 6.0
    /// Largeur des repères d’heure d’un cadran de 24 h.
    var hourWidth24 = 2.5
    /// Largeur des graduations intermédiaires (heures de 12 h et de 24 h).
    var minuteWidth = 1.2
    /// Filets de 166 et de 180 de rayon qui encadrent l’anneau et les graduations, sur les cadrans de 24 h.
    var showsRulesOn24Hour = false

    static let standard = TickMetrics()
}
