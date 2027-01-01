//
//  DialRenderModel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import SolarCore

/// Tout ce que le dessin d’un cadran lit, réuni et résolu une fois par image : le quoi et le quand (`state`,
/// `ring`, quantième et jour de la semaine), et ce qui sert à le dessiner (thème, aiguilles, métriques).
/// C’est ce que recevra un design (voir CHANTIERS.md, « Designs : moteur »).
nonisolated struct DialRenderModel {
    let state: ClockState
    let ring: SkyRing
    let dayNight: DayNightStyle
    /// Phase jour/nuit à afficher ; nil sans latitude (le jour est alors supposé).
    let isDaytime: Bool?
    /// La variante à dessiner (voir `DialVariant.resolve`). Un design sans variante nuit dessine la même chose.
    let variant: DialVariant
    let dayOfMonth: Int?
    let weekday: Int?
    /// Le jeu d’aiguilles demandé (`ClockSlot.handsID`) ; nil ou inconnu : celui du design.
    let handsID: String?
    /// « Differentiate Without Color » : traits aux frontières de l’anneau.
    let separators: Bool
    /// Les secondes en chiffres (heure légale, design qui les montre) : le design les dessine à la place du jour de la semaine.
    var numericSeconds = false
}
