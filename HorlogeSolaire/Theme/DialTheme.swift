//
//  DialTheme.swift
//  HorlogeSolaire
//

import SwiftUI
import SolarCore

/// Fond du cadran choisi par l’utilisateur.
enum DialBackground: String, CaseIterable {
    case light
    case dark
}

/// Fenêtre du quantième : un disque vu par une découpe, sans bord. L’ombre de la découpe
/// (lumière en haut à gauche) et un filet éclairé en bas et à droite suggèrent la profondeur.
nonisolated struct DateWindowStyle {
    let disc: Color
    let shadow: Color
    let shadowAlpha: Double
    let lip: Color
    let lipAlpha: Double
}

/// Jeu de couleurs du cadran : clair (« blanc horlogerie ») ou sombre. C’est le design qui choisit (`DialDesign.theme`).
nonisolated struct DialTheme {
    let faceHigh: SRGBColor
    let faceLow: SRGBColor
    let rule: Color
    let tickMinute: Color
    let tickOnDay: Color
    let tickHour: Color
    /// Sous-couche opaque des arcs de ciel hors jour ; nil sur fond sombre.
    let ringUnderlay: Color?
    let sun: Color
    let moon: Color
    let hands: HandColors
    let legalHands: HandColors
    /// Aiguille des secondes (cadran heure légale).
    let secondHand: Color
    let dateWindow: DateWindowStyle

    static let dark = DialTheme(
        faceHigh: Palette.dialHighRGB, faceLow: Palette.dialLowRGB,
        rule: Palette.dialRuleDark, tickMinute: Palette.tickMinute,
        tickOnDay: Palette.tickOnDark, tickHour: Palette.ivory,
        ringUnderlay: nil, sun: Palette.gold, moon: Palette.symbolMoon,
        hands: Palette.goldHands, legalHands: Palette.silverHands,
        secondHand: Palette.secondHandBluedBright,
        dateWindow: DateWindowStyle(disc: Palette.dateDiscDark,
                                    shadow: Palette.dateShadowDark, shadowAlpha: 0.75,
                                    lip: Palette.dateLipDark, lipAlpha: 0.6))

    static let light = DialTheme(
        faceHigh: Palette.paperHighRGB, faceLow: Palette.paperLowRGB,
        rule: Palette.paperRule, tickMinute: Palette.paperTickMinute,
        tickOnDay: Palette.paperTickDay, tickHour: Palette.paperInk,
        ringUnderlay: Palette.ringTrack, sun: Palette.paperSun, moon: Palette.paperMoon,
        hands: Palette.paperGoldHands, legalHands: Palette.steelHands,
        secondHand: Palette.secondHandBlued,
        dateWindow: DateWindowStyle(disc: Palette.dateDiscPaper,
                                    shadow: Palette.dateShadowPaper, shadowAlpha: 0.38,
                                    lip: Palette.dateLipPaper, lipAlpha: 0.9))
}
