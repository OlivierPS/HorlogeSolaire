//
//  Color+OKLCH.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

nonisolated extension Color {
    /// Couleur OKLCH (L entre 0 et 1, hue en degrés). Hors gamut sRGB, la chroma est réduite.
    static func oklch(_ lightness: Double, _ chroma: Double, _ hue: Double,
                      opacity: Double = 1) -> Color {
        let rgb = OKLCH.srgb(lightness: lightness, chroma: chroma, hue: hue)
        return Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: opacity)
    }
}
