//
//  SextantLook.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 01.01.2027.
//

import SwiftUI

/// Les couleurs du design Sextant, par variante (jour, nuit). La géométrie est dans `SextantMetrics`. La lunette (métal) ne
/// change pas entre le jour et la nuit : voir `bezelMetal`.
nonisolated struct SextantLook: Sendable {
    let face: Color
    /// La tige et l’index des aiguilles, leur liseré, et l’insert lumineux.
    let handBody: Color
    let handEdge: Color
    let lume: Color
    /// Les points des 5 minutes et les repères des minutes.
    let dot: Color
    /// Le reflet (au foyer), le bord plus sombre et le liseré des points.
    let dotHigh: Color
    let dotEdge: Color
    let dotRim: Color
    let tick: Color
    /// Les segments de la date (les segments éteints en sont une version très transparente).
    let segment: Color
    /// La trotteuse (or) : son capuchon et son trait.
    let secondHand: Color
    /// Le moyeu fait partie du corps de l’aiguille des minutes ; seul l’axe reste distinct.
    let pin: Color
    /// Halo des deux inserts lumineux des aiguilles (la nuit) ; nil le jour (ombre portée ordinaire).
    let glow: Color?

    // MARK: - Lunette

    /// Le métal de la lunette d’un design : le disque extérieur, le cercle intérieur (sens inversé pour l’acier, afin que les
    /// deux bandes d’acier se distinguent) et le filet de séparation.
    struct BezelMetal: Sendable {
        let outer: Gradient
        let inner: Gradient
        let innerReversed: Bool
        let separator: Color
    }

    static let steel = Gradient(stops: [
        .init(color: Color.oklch(0.970, 0.002, 248), location: 0),
        .init(color: Color.oklch(0.794, 0.007, 255), location: 0.35),
        .init(color: Color.oklch(0.930, 0.003, 248), location: 0.6),
        .init(color: Color.oklch(0.652, 0.007, 255), location: 1)
    ])

    static let gold = Gradient(stops: [
        .init(color: Color.oklch(0.880, 0.099, 90), location: 0),
        .init(color: Color.oklch(0.672, 0.112, 81), location: 0.5),
        .init(color: Color.oklch(0.825, 0.111, 89), location: 1)
    ])

    static func bezelMetal(_ bezel: SextantDesign.Bezel) -> BezelMetal {
        switch bezel {
        case .steel:
            BezelMetal(outer: steel, inner: steel, innerReversed: true, separator: Color.oklch(0.488, 0.007, 256))
        case .gold:
            BezelMetal(outer: gold, inner: steel, innerReversed: false, separator: Color.oklch(0.442, 0.028, 73))
        }
    }

    // MARK: - Variantes

    // Or commun à la lunette Gold, aux aiguilles et au moyeu intégré.
    static let handGold = Color.oklch(0.737, 0.101, 83)
    static let goldDayFace = Color.oklch(0.220, 0.004, 90)
    static let goldDayTrack = Color.oklch(0.280, 0.004, 90)
    static let goldNightFace = Color.oklch(0.110, 0.002, 90)
    static let goldNightTrack = Color.oklch(0.145, 0.002, 90)

    static let faceColor = Color.oklch(0.097, 0, 90)
    static let edgeColor = Color.oklch(0.190, 0.004, 107)
    static let pinColor = Color.oklch(0.178, 0, 90)

    /// Jour : aiguilles et points dorés, insert crème.
    static let day = SextantLook(
        face: faceColor, handBody: handGold, handEdge: edgeColor, lume: Color.oklch(0.924, 0.041, 93),
        dot: Color.oklch(0.789, 0.103, 84), dotHigh: Color.oklch(0.900, 0.085, 92),
        dotEdge: Color.oklch(0.660, 0.105, 78), dotRim: Color.oklch(0.450, 0.080, 72),
        tick: Color.oklch(0.685, 0.004, 107), segment: Color.oklch(0.827, 0.078, 91), secondHand: handGold,
        pin: pinColor, glow: nil)

    /// Nuit : le corps des aiguilles et le moyeu en anthracite ; inserts et points « phosphorescents » (vert très pâle) avec
    /// halo ; les segments de la date en bronze (un LCD n’est pas une LED : il ne s’allume pas en vert).
    static let night: SextantLook = {
        let anthracite = Color.oklch(0.297, 0.009, 89)
        return SextantLook(
            face: faceColor, handBody: anthracite, handEdge: edgeColor, lume: Color.oklch(0.934, 0.069, 151),
            dot: Color.oklch(0.907, 0.090, 152), dotHigh: Color.oklch(0.975, 0.050, 152),
            dotEdge: Color.oklch(0.780, 0.090, 152), dotRim: Color.oklch(0.400, 0.060, 152),
            tick: Color.oklch(0.604, 0.009, 157), segment: Color.oklch(0.568, 0.076, 87), secondHand: Color.oklch(0.568, 0.076, 87),
            pin: pinColor, glow: Color.oklch(0.934, 0.069, 151))
    }()

    /// Les traits des séparateurs de l’anneau : les mêmes dans les deux variantes. Le symbole jour/nuit a la couleur des
    /// segments de la date (`segment`).
    static let separatorLine = Color.oklch(0.948, 0.019, 83)
    static let separatorOutline = Color.oklch(0, 0, 0)

    // Acier satiné : même luminosité de départ que l’or, chroma presque nul.
    static let handSteel = Color.oklch(0.737, 0.006, 255)
    private static let steelDay = day.withSteelMetal(isNight: false)
    private static let steelNight = night.withSteelMetal(isNight: true)

    private func withSteelMetal(isNight: Bool) -> SextantLook {
        SextantLook(
            face: face, handBody: isNight ? handBody : Self.handSteel, handEdge: handEdge, lume: lume,
            dot: dot, dotHigh: dotHigh, dotEdge: dotEdge,
            dotRim: Color.oklch(isNight ? 0.400 : 0.450, 0.004, 255), tick: tick, segment: segment,
            secondHand: isNight ? Color.oklch(0.568, 0.006, 255) : Self.handSteel,
            pin: pin, glow: glow)
    }

    static func resolve(_ variant: DialVariant, bezel: SextantDesign.Bezel) -> SextantLook {
        if bezel == .steel { return variant == .night ? steelNight : steelDay }
        return resolve(variant)
    }

    static func resolve(_ variant: DialVariant) -> SextantLook {
        variant == .night ? night : day
    }
}
