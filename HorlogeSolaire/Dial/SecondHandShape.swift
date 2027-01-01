//
//  SecondHandShape.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 02.01.2027.
//

import SwiftUI

/// La forme de la trotteuse d’un design, en unités du cadran (pivot en 0, 0, pointe vers le haut). La trotteuse est une vue à
/// part (`SecondHandView`) : le design ne la dessine pas, il dit seulement à quoi elle ressemble (`DialDesign.secondHandShape`).
/// Sa couleur vient de `DialDesign.secondHandColor`.
nonisolated struct SecondHandShape: Equatable, Sendable {
    /// Du pivot à la pointe, et derrière le pivot (la queue).
    var tip: Double
    var tail: Double
    var width: Double
    /// Bouts arrondis (sinon, droits).
    var roundCaps: Bool
    /// Le contrepoids : un disque sur la queue (rayon 0 : aucun) à la hauteur `counterweightY` sous le pivot.
    var counterweightRadius: Double
    var counterweightY: Double
    /// Le capuchon au pivot et son axe (le point de couleur `pinColor`).
    var capRadius: Double
    var pinRadius: Double
    var pinColor: Color
    /// L’ombre portée.
    var shadowOpacity: Double
    var shadowRadius: Double
    var shadowOffset: CGSize

    /// La trotteuse de Classic et de Noon : le défaut de tous les designs.
    static let standard = SecondHandShape(
        tip: 170, tail: 38, width: 1.6, roundCaps: true,
        counterweightRadius: 4.5, counterweightY: 30,
        capRadius: 4.5, pinRadius: 1.8, pinColor: Palette.dialLow,
        shadowOpacity: 0.5, shadowRadius: 4, shadowOffset: CGSize(width: 2, height: 3))
}
