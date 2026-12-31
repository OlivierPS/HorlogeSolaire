//
//  ClassicLook.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import SolarCore

/// Jeu de couleurs d’un couple d’aiguilles (facettes claire et sombre) et de son pivot.
nonisolated struct HandColors {
    let hourLight: Color
    let hourDark: Color
    let minuteLight: Color
    let minuteDark: Color
    let edge: Color
    let pivot: Color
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

/// Toutes les couleurs du cadran de Classic, en littéraux OKLCH (`Color.oklch(luminosité, chroma, teinte)`, la teinte en
/// degrés), rangés par rôle. Pour changer une couleur, on modifie sa valeur ici : les aperçus se rafraîchissent d’eux-mêmes
/// (voir les nuanciers de `PaletteSwatches.swift`). Une variante de couleurs est une autre valeur de cette structure, donnée
/// à un `ClassicDesign` (`look`, `nightLook`). Les couleurs de l’interface et des zones du ciel restent
/// dans `Palette`, celles de Noon dans `NoonLook`.
nonisolated struct ClassicLook {
    // Fond, filets, index et chiffres
    let faceHigh: SRGBColor
    let faceLow: SRGBColor
    let rule: Color
    let tickMinute: Color
    let tickOnDay: Color
    let tickHour: Color
    /// Sous-couche opaque des arcs de ciel hors jour ; nil sur fond sombre.
    let ringUnderlay: Color?
    // Symbole jour/nuit
    let sun: Color
    let moon: Color
    // Aiguilles
    let hands: HandColors
    let legalHands: HandColors
    /// Aiguille des secondes (cadran heure légale).
    let secondHand: Color
    let dateWindow: DateWindowStyle
    // Lunette, liseré, axe du pivot, séparateurs de l’anneau et index sur le ciel : les mêmes sur les deux looks.
    let bezel: Color
    let rim: Color
    let pin: Color
    let ringSeparatorOutline: Color
    let ringSeparatorLine: Color
    let tickOnLightZone: Color
    let tickOnDarkZone: Color

    // MARK: Communs aux deux looks

    private static let commonBezel = Color.oklch(0.125, 0.020, 262)
    private static let commonRim = Color.oklch(0.792, 0.086, 84)
    private static let commonPin = Color.oklch(0.165, 0.030, 260)
    private static let commonSeparatorLine = Color.oklch(0.948, 0.019, 83)
    private static let commonTickOnLightZone = Color.oklch(0.165, 0.030, 260)
    private static let commonTickOnDarkZone = Color.oklch(0.865, 0.020, 88)

    // MARK: Sombre

    static let dark = ClassicLook(
        faceHigh: OKLCH.srgb(lightness: 0.270, chroma: 0.045, hue: 257),
        faceLow: OKLCH.srgb(lightness: 0.165, chroma: 0.030, hue: 260),
        rule: Color.oklch(0.37, 0.032, 258),
        tickMinute: Color.oklch(0.54, 0.011, 258),
        tickOnDay: Color.oklch(0.865, 0.020, 88),
        tickHour: Color.oklch(0.948, 0.019, 83),
        ringUnderlay: nil,
        sun: Color.oklch(0.792, 0.086, 84),
        moon: Color.oklch(0.88, 0.03, 255),
        // Aiguilles dorées
        hands: HandColors(
            hourLight: Color.oklch(0.873, 0.071, 87), hourDark: Color.oklch(0.657, 0.082, 84),
            minuteLight: Color.oklch(0.873, 0.071, 87), minuteDark: Color.oklch(0.657, 0.082, 84),
            edge: Color.oklch(0.257, 0.024, 77), pivot: Color.oklch(0.792, 0.086, 84)),
        // Aiguilles argent (heure légale)
        legalHands: HandColors(
            hourLight: Color.oklch(0.880, 0.010, 250), hourDark: Color.oklch(0.640, 0.014, 250),
            minuteLight: Color.oklch(0.880, 0.010, 250), minuteDark: Color.oklch(0.640, 0.014, 250),
            edge: Color.oklch(0.260, 0.015, 250), pivot: Color.oklch(0.800, 0.010, 250)),
        // Acier bleui, façon Breguet, sur cadran sombre
        secondHand: Color.oklch(0.66, 0.14, 252),
        dateWindow: DateWindowStyle(
            disc: Color.oklch(0.135, 0.020, 261),
            shadow: Color.oklch(0.02, 0.010, 262), shadowAlpha: 0.75,
            lip: Color.oklch(0.42, 0.030, 258), lipAlpha: 0.6),
        bezel: commonBezel, rim: commonRim, pin: commonPin,
        ringSeparatorOutline: commonPin, ringSeparatorLine: commonSeparatorLine,
        tickOnLightZone: commonTickOnLightZone, tickOnDarkZone: commonTickOnDarkZone)

    // MARK: Clair (« blanc horlogerie »)

    static let light = ClassicLook(
        faceHigh: OKLCH.srgb(lightness: 0.990, chroma: 0.004, hue: 95),
        faceLow: OKLCH.srgb(lightness: 0.950, chroma: 0.008, hue: 90),
        rule: Color.oklch(0.82, 0.008, 90),
        tickMinute: Color.oklch(0.55, 0.010, 258),
        tickOnDay: Color.oklch(0.40, 0.012, 254),
        tickHour: Color.oklch(0.25, 0.012, 254),
        ringUnderlay: Color.oklch(0.25, 0.016, 252),
        sun: Color.oklch(0.62, 0.13, 80),
        moon: Color.oklch(0.40, 0.05, 260),
        // Aiguilles dorées sur cadran clair
        hands: HandColors(
            hourLight: Color.oklch(0.72, 0.11, 87), hourDark: Color.oklch(0.54, 0.10, 82),
            minuteLight: Color.oklch(0.72, 0.11, 87), minuteDark: Color.oklch(0.54, 0.10, 82),
            edge: Color.oklch(0.257, 0.024, 77), pivot: Color.oklch(0.60, 0.11, 84)),
        // Aiguilles acier sur cadran clair (heure légale)
        legalHands: HandColors(
            hourLight: Color.oklch(0.50, 0.012, 250), hourDark: Color.oklch(0.34, 0.012, 250),
            minuteLight: Color.oklch(0.50, 0.012, 250), minuteDark: Color.oklch(0.34, 0.012, 250),
            edge: Color.oklch(0.20, 0.015, 250), pivot: Color.oklch(0.42, 0.012, 250)),
        // Acier bleui, façon Breguet, sur cadran clair
        secondHand: Color.oklch(0.42, 0.15, 262),
        dateWindow: DateWindowStyle(
            disc: Color.oklch(0.972, 0.006, 92),
            shadow: Color.oklch(0.22, 0.015, 75), shadowAlpha: 0.38,
            lip: Color.oklch(1.0, 0, 0), lipAlpha: 0.9),
        bezel: commonBezel, rim: commonRim, pin: commonPin,
        ringSeparatorOutline: commonPin, ringSeparatorLine: commonSeparatorLine,
        tickOnLightZone: commonTickOnLightZone, tickOnDarkZone: commonTickOnDarkZone)

    // MARK: Nuancier

    /// Chaque rôle avec sa couleur, pour le nuancier du cadran.
    var swatches: [(name: String, color: Color)] {
        var list: [(name: String, color: Color)] = [
            ("faceHigh", Color(srgb: faceHigh)), ("faceLow", Color(srgb: faceLow)),
            ("rule", rule), ("tickMinute", tickMinute), ("tickOnDay", tickOnDay), ("tickHour", tickHour)
        ]
        if let ringUnderlay { list.append(("ringUnderlay", ringUnderlay)) }
        list += [
            ("sun", sun), ("moon", moon), ("secondHand", secondHand),
            ("hands.hourLight", hands.hourLight), ("hands.hourDark", hands.hourDark),
            ("hands.minuteLight", hands.minuteLight), ("hands.minuteDark", hands.minuteDark),
            ("hands.edge", hands.edge), ("hands.pivot", hands.pivot),
            ("legal.hourLight", legalHands.hourLight), ("legal.hourDark", legalHands.hourDark),
            ("legal.minuteLight", legalHands.minuteLight), ("legal.minuteDark", legalHands.minuteDark),
            ("legal.edge", legalHands.edge), ("legal.pivot", legalHands.pivot),
            ("window.disc", dateWindow.disc), ("window.shadow", dateWindow.shadow), ("window.lip", dateWindow.lip),
            ("bezel", bezel), ("rim", rim), ("pin", pin),
            ("ringSeparatorOutline", ringSeparatorOutline), ("ringSeparatorLine", ringSeparatorLine),
            ("tickOnLightZone", tickOnLightZone), ("tickOnDarkZone", tickOnDarkZone)
        ]
        return list
    }
}
