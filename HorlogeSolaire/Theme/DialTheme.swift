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
struct DateWindowStyle {
    let disc: Color
    let shadow: Color
    let shadowAlpha: Double
    let lip: Color
    let lipAlpha: Double
}

/// Jeu de couleurs du cadran : clair (« blanc horlogerie »), sombre, ou sombre teinté (jour en mode Background).
struct DialTheme {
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
    /// Teinte posée sur la face (cadran sombre, jour, indicateur Background) ; nil sinon.
    var dayTint: Color?

    static let dark = DialTheme(
        faceHigh: Palette.dialHighRGB, faceLow: Palette.dialLowRGB,
        rule: Palette.dialRuleDark, tickMinute: Palette.tickMinute,
        tickOnDay: Palette.tickOnDark, tickHour: Palette.ivory,
        ringUnderlay: nil, sun: Palette.gold, moon: Palette.symbolMoon,
        hands: Palette.goldHands, legalHands: Palette.silverHands,
        secondHand: Palette.secondHandBluedBright,
        dateWindow: DateWindowStyle(disc: Palette.dateDiscDark,
                                    shadow: Palette.dateShadowDark, shadowAlpha: 0.75,
                                    lip: Palette.dateLipDark, lipAlpha: 0.6),
        dayTint: nil)

    static let darkDay: DialTheme = {
        var theme = dark
        theme.dayTint = Palette.dayTint
        return theme
    }()

    static let light = DialTheme(
        faceHigh: Palette.paperHighRGB, faceLow: Palette.paperLowRGB,
        rule: Palette.paperRule, tickMinute: Palette.paperTickMinute,
        tickOnDay: Palette.paperTickDay, tickHour: Palette.paperInk,
        ringUnderlay: Palette.ringTrack, sun: Palette.paperSun, moon: Palette.paperMoon,
        hands: Palette.paperGoldHands, legalHands: Palette.steelHands,
        secondHand: Palette.secondHandBlued,
        dateWindow: DateWindowStyle(disc: Palette.dateDiscPaper,
                                    shadow: Palette.dateShadowPaper, shadowAlpha: 0.38,
                                    lip: Palette.dateLipPaper, lipAlpha: 0.9),
        dayTint: nil)

    /// Table de vérité : fond choisi × indicateur jour/nuit × soleil au-dessus de l’horizon.
    /// Sans latitude (`isDaytime == nil`), le jour est supposé, sans teinte.
    static func resolve(background: DialBackground, dayNight: DayNightStyle,
                        isDaytime: Bool?) -> DialTheme {
        let byBackground = dayNight == .background
        switch background {
        case .light: return byBackground && isDaytime == false ? .dark : .light
        case .dark: return byBackground && isDaytime == true ? .darkDay : .dark
        }
    }
}
