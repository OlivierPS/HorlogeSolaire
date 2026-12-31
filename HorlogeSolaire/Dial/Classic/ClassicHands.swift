//
//  ClassicHands.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI

/// Géométrie d’une aiguille Dauphine : un cerf-volant effilé à deux facettes (unités du cadran, 0 au pivot, pointe vers le
/// haut). La pointe est à `tip` du pivot, les épaules à `shoulderDistance` avec une demi-largeur de `shoulderHalfWidth`,
/// la queue à `tail` de l’autre côté.
nonisolated struct DauphineHand: Equatable, Sendable {
    var tip: Double
    var shoulderHalfWidth: Double
    var shoulderDistance: Double
    var tail: Double

    var length: Double { tip }
}

/// Géométrie d’une aiguille Breguet : une tige, un anneau (la « pomme ») et une pointe fine.
nonisolated struct BreguetHand: Equatable, Sendable {
    var tail: Double
    var base: Double
    var neck: Double
    var ringY: Double
    var ringR: Double
    var ringW: Double
    var tipW: Double
    var tipY: Double

    var length: Double { -tipY }
}

/// La forme d’un jeu d’aiguilles de Classic : le type de dessin et la géométrie de chacune des deux aiguilles.
nonisolated enum ClassicHandShape: Equatable, Sendable {
    case dauphine(hour: DauphineHand, minute: DauphineHand)
    case breguet(hour: BreguetHand, minute: BreguetHand)
}

/// Un jeu d’aiguilles de Classic, comme une donnée : son identifiant (`ClockSlot.handsID`, stable à vie), son titre dans le
/// menu « Hands style » et sa forme. Un nouveau jeu est une ligne de plus dans la liste d’un design ; un nouveau type de
/// dessin (autre qu’une Dauphine ou une Breguet) est un cas de `ClassicHandShape` et son dessin dans `HandPainter`.
nonisolated struct ClassicHandSet: Identifiable, Sendable {
    let id: String
    let title: LocalizedStringResource
    var shape: ClassicHandShape

    /// Les jeux de Classic, dans l’ordre du menu ; le premier est celui par défaut.
    static let standard: [ClassicHandSet] = [
        ClassicHandSet(
            id: "dauphine", title: "Dauphine",
            shape: .dauphine(hour: DauphineHand(tip: 108, shoulderHalfWidth: 8, shoulderDistance: 34, tail: 16),
                             minute: DauphineHand(tip: 158, shoulderHalfWidth: 5.5, shoulderDistance: 44, tail: 22))),
        ClassicHandSet(
            id: "breguet", title: "Breguet",
            shape: .breguet(hour: BreguetHand(tail: 14, base: 3.2, neck: 2.2, ringY: -78, ringR: 8.5,
                                              ringW: 3, tipW: 2, tipY: -114),
                            minute: BreguetHand(tail: 20, base: 2.6, neck: 1.6, ringY: -128, ringR: 6,
                                                ringW: 2.4, tipW: 1.5, tipY: -162)))
    ]
}
