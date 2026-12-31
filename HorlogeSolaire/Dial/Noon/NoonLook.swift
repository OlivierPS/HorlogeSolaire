//
//  NoonLook.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI

/// Les couleurs du design Noon, par variante. La géométrie est dans `NoonMetrics`.
nonisolated struct NoonLook: Sendable {
    /// Les trois tons du métal de la lunette (reflet, ton moyen, ombre), qui sont aussi ceux du point de midi.
    let bezelLight: Color
    let bezelMid: Color
    let bezelDark: Color
    /// Les deux facettes des aiguilles, leur liseré et leur pivot.
    let handLight: Color
    let handDark: Color
    let handEdge: Color
    let hub: Color
    /// Halo des aiguilles « phosphorescentes » ; nil le jour (ombre portée ordinaire).
    let glow: Color?

    /// Le disque : noir, avec un reflet à peine perceptible (entre l’imitation et l’interprétation graphique).
    static let faceHigh = Color.oklch(0.15, 0.01, 250)
    static let faceLow = Color.oklch(0.045, 0.004, 250)

    /// Le symbole jour/nuit (soleil doré, lune pâle), les traits ivoire des séparateurs de l’anneau et l’ombre portée des
    /// aiguilles de jour : les mêmes dans les deux variantes.
    static let sun = Color.oklch(0.792, 0.086, 84)
    static let moon = Color.oklch(0.88, 0.03, 255)
    static let separatorLine = Color.oklch(0.948, 0.019, 83)
    static let shadow = Color.oklch(0, 0, 0)
    /// L’argent du liseré d’un bord de verre (`NoonMetrics.glassEdge`).
    static let edgeSilver = Color.oklch(0.93, 0.01, 250)

    /// Jour : or de la lunette, aiguilles dorées.
    static let day = NoonLook(
        bezelLight: Color.oklch(0.92, 0.08, 92), bezelMid: Color.oklch(0.792, 0.086, 84),
        bezelDark: Color.oklch(0.50, 0.085, 72),
        handLight: Color.oklch(0.873, 0.071, 87), handDark: Color.oklch(0.657, 0.082, 84),
        handEdge: Color.oklch(0.257, 0.024, 77),
        hub: Color.oklch(0.792, 0.086, 84), glow: nil)

    /// Nuit : bronze noirci, aiguilles « phosphorescentes » (vert très pâle). `brightness` multiplie la luminosité
    /// des aiguilles et de leur halo (1 : valeurs de base ; voir `NoonMetrics.nightHandBrightness`).
    static func night(brightness: Double) -> NoonLook {
        func lit(_ lightness: Double) -> Double { min(max(lightness * brightness, 0), 1) }
        return NoonLook(
            bezelLight: Color.oklch(0.36, 0.035, 62), bezelMid: Color.oklch(0.25, 0.03, 58),
            bezelDark: Color.oklch(0.11, 0.02, 55),
            handLight: Color.oklch(lit(0.88), 0.08, 150), handDark: Color.oklch(lit(0.75), 0.11, 150),
            handEdge: Color.oklch(lit(0.55), 0.09, 150), hub: Color.oklch(lit(0.80), 0.09, 150),
            glow: Color.oklch(lit(0.75), 0.14, 150))
    }

    static func resolve(_ variant: DialVariant, nightHandBrightness: Double) -> NoonLook {
        variant == .night ? night(brightness: nightHandBrightness) : day
    }
}
