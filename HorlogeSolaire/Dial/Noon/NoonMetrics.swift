//
//  NoonMetrics.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation

/// Tous les réglages numériques du design Noon, en unités du cadran (repère de 400 : centre en 0, le haut est en -y).
/// C’est ici, et seulement ici, qu’on règle la géométrie : `NoonDesign` n’a aucun nombre en dur. Les couleurs sont dans
/// `NoonLook`.
///
/// Réglage à l’œil : afficher l’aperçu « Noon, tuner » de `NoonTuner.swift`, bouger les curseurs, puis « Copy Swift code »
/// et coller le résultat à la place de `standard`, plus bas.
nonisolated struct NoonMetrics: Equatable, Sendable {

    // MARK: - Formes

    /// Une aiguille : pointe vers le haut, pivot en 0. Un cerf-volant dont la plus grande largeur est à l’épaule.
    struct Hand: Equatable, Sendable {
        /// Du pivot à la pointe.
        var length: Double
        /// Demi-largeur à l’épaule.
        var shoulderHalfWidth: Double
        /// Du pivot à l’épaule (0 : au pivot ; plus grand : plus loin vers la pointe).
        var shoulderDistance: Double
        /// Longueur de la queue, derrière le pivot.
        var tail: Double
    }

    struct HandPair: Equatable, Sendable {
        var hour: Hand
        var minute: Hand
    }

    /// Un gradin de la lunette : un cercle de rayon `radius`, épais de `width`, dont le dégradé est tourné de `angle` degrés.
    struct BezelStep: Equatable, Sendable {
        var radius: Double
        var width: Double
        var angle: Double
    }

    // MARK: - Réglages

    // Aiguilles
    var regularHands: HandPair
    var longHands: HandPair
    /// Rayon du pivot (le disque au centre) et de sa goupille.
    var pivotRadius: Double
    var pinRadius: Double

    // Disque et lunette
    var faceRadius: Double
    var bezelSteps: [BezelStep]
    /// Rayons des filets sombres entre les gradins.
    var bezelSeparators: [Double]
    /// Rayons des filets du bord extérieur et du bord intérieur (contre le disque).
    var bezelOuterEdge: Double
    var bezelInnerEdge: Double

    // Point de midi
    var dotRadius: Double
    /// Ordonnée du centre du point (négative : au-dessus du centre).
    var dotCenterY: Double

    // Anneau du ciel (liseré)
    var ringRadius: Double
    var ringWidth: Double
    /// Part de l’opacité de l’anneau conservée dans la variante nuit (1 : inchangée).
    var nightRingDimming: Double

    // Symbole jour/nuit
    /// Ordonnée du centre du symbole (positive : sous le centre).
    var symbolY: Double

    // Halo des aiguilles de nuit
    var nightGlowRadius: Double
    var nightGlowOpacity: Double
    /// Luminosité des aiguilles « phosphorescentes » : 1 = valeurs de base de `NoonLook`, moins = plus sombre,
    /// plus = plus clair.
    var nightHandBrightness: Double

    // MARK: - Valeurs retenues (collez ici le résultat de « Copy Swift code »)

    static let standard = NoonMetrics(
        regularHands: HandPair(hour: Hand(length: 80, shoulderHalfWidth: 6.3, shoulderDistance: 1.8, tail: 20),
                               minute: Hand(length: 124, shoulderHalfWidth: 6, shoulderDistance: 1.8, tail: 18)),
        longHands: HandPair(hour: Hand(length: 98, shoulderHalfWidth: 6.3, shoulderDistance: 1.8, tail: 20),
                            minute: Hand(length: 146, shoulderHalfWidth: 6.3, shoulderDistance: 1.8, tail: 18)),
        pivotRadius: 4.2, pinRadius: 1.6,
        faceRadius: 164,
        bezelSteps: [BezelStep(radius: 188, width: 12, angle: -50),
                     BezelStep(radius: 177, width: 10, angle: -30),
                     BezelStep(radius: 168.5, width: 7, angle: -70)],
        bezelSeparators: [182, 172],
        bezelOuterEdge: 194, bezelInnerEdge: 165,
        dotRadius: 12, dotCenterY: -134,
        ringRadius: 155, ringWidth: 2.4, nightRingDimming: 0.5,
        symbolY: 118,
        nightGlowRadius: 5, nightGlowOpacity: 0.5,
        nightHandBrightness: 0.8)
    // MARK: - Export

    /// Le texte Swift de `standard` pour ces valeurs.
    var swiftSource: String {
        func n(_ value: Double) -> String { String(format: "%g", value) }
        func hand(_ h: Hand) -> String {
            "Hand(length: \(n(h.length)), shoulderHalfWidth: \(n(h.shoulderHalfWidth)), "
                + "shoulderDistance: \(n(h.shoulderDistance)), tail: \(n(h.tail)))"
        }
        func pair(_ p: HandPair) -> String {
            "HandPair(hour: \(hand(p.hour)),\n                               minute: \(hand(p.minute)))"
        }
        let steps = bezelSteps
            .map { "BezelStep(radius: \(n($0.radius)), width: \(n($0.width)), angle: \(n($0.angle)))" }
            .joined(separator: ",\n                     ")
        let separators = bezelSeparators.map { n($0) }.joined(separator: ", ")
        let lines = [
            "    static let standard = NoonMetrics(",
            "        regularHands: \(pair(regularHands)),",
            "        longHands: \(pair(longHands)),",
            "        pivotRadius: \(n(pivotRadius)), pinRadius: \(n(pinRadius)),",
            "        faceRadius: \(n(faceRadius)),",
            "        bezelSteps: [\(steps)],",
            "        bezelSeparators: [\(separators)],",
            "        bezelOuterEdge: \(n(bezelOuterEdge)), bezelInnerEdge: \(n(bezelInnerEdge)),",
            "        dotRadius: \(n(dotRadius)), dotCenterY: \(n(dotCenterY)),",
            "        ringRadius: \(n(ringRadius)), ringWidth: \(n(ringWidth)), nightRingDimming: \(n(nightRingDimming)),",
            "        symbolY: \(n(symbolY)),",
            "        nightGlowRadius: \(n(nightGlowRadius)), nightGlowOpacity: \(n(nightGlowOpacity)),",
            "        nightHandBrightness: \(n(nightHandBrightness)))"
        ]
        return lines.joined(separator: "\n")
    }
}
