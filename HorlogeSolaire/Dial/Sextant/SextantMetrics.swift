//
//  SextantMetrics.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 01.01.2027.
//

import Foundation

/// Tous les réglages numériques du design Sextant, en unités du cadran (repère de 400 : centre en 0, le haut est en -y).
/// C’est ici, et seulement ici, qu’on règle la géométrie : `SextantDesign` n’a aucun nombre en dur. Les couleurs sont dans
/// `SextantLook`. Les deux lunettes (acier, dorée) partagent les mêmes nombres.
nonisolated struct SextantMetrics: Equatable, Sendable {

    // MARK: - Aiguilles

    /// Une aiguille « seringue » : une tige fine du moyeu à l’index, puis l’index, une capsule qui porte l’insert lumineux.
    struct Hand: Equatable, Sendable {
        /// Du pivot au début de l’index.
        var stemLength: Double
        /// Longueur de l’index (la pointe est à `stemLength + indexLength` du pivot).
        var indexLength: Double

        var length: Double { stemLength + indexLength }
    }

    var hour = Hand(stemLength: 32, indexLength: 64.1)
    var minute = Hand(stemLength: 35, indexLength: 109.9)
    /// Largeur de la tige et de l’index (les rayons des coins en découlent : la demi-largeur).
    var stemWidth = 3.6
    var indexWidth = 8.8
    /// L’insert lumineux : retrait aux deux bouts de l’index, et de chaque côté.
    var lumeEndInset = 4.7
    var lumeSideInset = 2.1
    /// Le moyeu et l’axe (le point noir).
    var hubRadius = 8.5
    var pinRadius = 2.0

    // MARK: - Lunette et fond

    /// Le disque extérieur (métal de la lunette), son filet de séparation, le cercle intérieur (centre et épaisseur) et le fond.
    var outerRadius = 200.0
    var separatorRadius = 186.0
    var innerRingRadius = 180.5
    var innerRingWidth = 7.0
    var faceRadius = 177.0

    // MARK: - Graduations

    /// Les repères des minutes vont tous jusqu’à `tickInnerRadius` ; les minutes 1 et 4 de chaque intervalle de 5 minutes
    /// partent de `tickOuterRadius`, les minutes 2 et 3 de `shortTickOuterRadius`. Les points des 5 minutes occupent
    /// exactement la bande des minutes 1 et 4.
    var tickOuterRadius = 172.0
    var shortTickOuterRadius = 166.0
    var tickInnerRadius = 160.0
    var tickWidth = 1.2

    var dotRadius: Double { (tickOuterRadius - tickInnerRadius) / 2 }
    var dotCenterRadius: Double { (tickOuterRadius + tickInnerRadius) / 2 }

    static let standard = SextantMetrics()
}
