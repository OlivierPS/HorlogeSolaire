//
//  Palette.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

nonisolated extension Color {
    init(srgb rgb: SRGBColor, opacity: Double = 1) {
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: opacity)
    }
}

/// Jeu de couleurs d'un couple d'aiguilles (facettes claire et sombre) et de son pivot.
nonisolated struct HandColors {
    let hourLight: Color
    let hourDark: Color
    let minuteLight: Color
    let minuteDark: Color
    let edge: Color
    let pivot: Color
}

nonisolated enum Palette {
    // Interface
    static let pageBackgroundDefault = Color.oklch(0.195, 0.022, 258)
    static let pageBlack = Color.oklch(0, 0, 0)
    /// Fond de l’app : gris-bleu très sombre, ou noir franc si « Black background » est activé.
    /// Lu à chaque rendu ; l’écran principal observe le réglage et redessine ses sous-vues.
    @MainActor static var pageBackground: Color {
        UserDefaults.standard.bool(forKey: PrefKey.blackBackground) ? pageBlack : pageBackgroundDefault
    }
    static let ivory = Color.oklch(0.948, 0.019, 83)
    static let gold = Color.oklch(0.792, 0.086, 84)
    static let textMid = Color.oklch(0.792, 0, 0)
    static let textDim = Color.oklch(0.683, 0, 0)
    static let textFaint = Color.oklch(0.627, 0, 0)

    // Cadran
    static let bezel = Color.oklch(0.125, 0.020, 262)
    static let dialHighRGB = OKLCH.srgb(lightness: 0.270, chroma: 0.045, hue: 257)
    static let dialLowRGB = OKLCH.srgb(lightness: 0.165, chroma: 0.030, hue: 260)
    static let dialHigh = Color(srgb: dialHighRGB)
    static let dialLow = Color(srgb: dialLowRGB)
    static let rule = Color.oklch(0.366, 0.015, 260)
    static let dialRuleDark = Color.oklch(0.37, 0.032, 258)
    static let tickMinute = Color.oklch(0.54, 0.011, 258)
    static let shadow = Color.oklch(0, 0, 0)

    // Aiguilles dorées
    static let handHourLight = Color.oklch(0.926, 0.041, 90)
    static let handHourDark = Color.oklch(0.721, 0.070, 85)
    static let handMinuteLight = Color.oklch(0.873, 0.071, 87)
    static let handMinuteDark = Color.oklch(0.657, 0.082, 84)
    static let handEdge = Color.oklch(0.257, 0.024, 77)

    // Aiguilles argent (cadran heure légale)
    static let silverHourLight = Color.oklch(0.930, 0.008, 250)
    static let silverHourDark = Color.oklch(0.720, 0.012, 250)
    static let silverMinuteLight = Color.oklch(0.880, 0.010, 250)
    static let silverMinuteDark = Color.oklch(0.640, 0.014, 250)
    static let silverEdge = Color.oklch(0.260, 0.015, 250)
    static let silverPivot = Color.oklch(0.800, 0.010, 250)

    // Aiguille des secondes (cadran heure légale) : acier bleui, façon Breguet.
    static let secondHandBlued = Color.oklch(0.42, 0.15, 262)        // sur cadran clair
    static let secondHandBluedBright = Color.oklch(0.66, 0.14, 252)  // sur cadran sombre

    static let goldHands = HandColors(
        hourLight: handMinuteLight, hourDark: handMinuteDark,
        minuteLight: handMinuteLight, minuteDark: handMinuteDark,
        edge: handEdge, pivot: gold)
    static let silverHands = HandColors(
        hourLight: silverMinuteLight, hourDark: silverMinuteDark,
        minuteLight: silverMinuteLight, minuteDark: silverMinuteDark,
        edge: silverEdge, pivot: silverPivot)

    // Ciel (opaques : la valeur OKLCH est la couleur affichée)
    static let zoneGold = Color.oklch(0.86, 0.10, 85)
    static let zoneCivil = Color.oklch(0.80, 0.10, 245)
    static let zoneNautical = Color.oklch(0.64, 0.15, 255)
    static let zoneAstronomical = Color.oklch(0.47, 0.15, 265)
    static let zoneNight = Color.oklch(0.32, 0.09, 272)
    static let stripDay = Color.oklch(0.95, 0.02, 95)
    static let tickOnLight = dialLow
    static let tickOnDark = Color.oklch(0.865, 0.020, 88)

    // Indication jour/nuit
    static let dayTint = Color.oklch(0.62, 0.05, 245, opacity: 0.20)
    static let symbolMoon = Color.oklch(0.88, 0.03, 255)

    // Cadran clair (« blanc horlogerie »)
    static let paperHighRGB = OKLCH.srgb(lightness: 0.990, chroma: 0.004, hue: 95)
    static let paperLowRGB = OKLCH.srgb(lightness: 0.950, chroma: 0.008, hue: 90)
    static let paperHigh = Color(srgb: paperHighRGB)
    static let paperLow = Color(srgb: paperLowRGB)
    static let paperRule = Color.oklch(0.82, 0.008, 90)
    static let paperTickMinute = Color.oklch(0.55, 0.010, 258)
    static let paperTickDay = Color.oklch(0.40, 0.012, 254)
    static let paperInk = Color.oklch(0.25, 0.012, 254)
    static let ringTrack = Color.oklch(0.25, 0.016, 252)
    static let paperSun = Color.oklch(0.62, 0.13, 80)
    static let paperMoon = Color.oklch(0.40, 0.05, 260)

    // Fenêtre du quantième : disque, ombre portée par la découpe, bord éclairé
    static let dateDiscPaper = Color.oklch(0.972, 0.006, 92)
    static let dateDiscDark = Color.oklch(0.135, 0.020, 261)
    static let dateShadowPaper = Color.oklch(0.22, 0.015, 75)
    static let dateShadowDark = Color.oklch(0.02, 0.010, 262)
    static let dateLipPaper = Color.oklch(1.0, 0, 0)
    static let dateLipDark = Color.oklch(0.42, 0.030, 258)

    // Aiguilles dorées sur cadran clair
    static let paperHandLight = Color.oklch(0.72, 0.11, 87)
    static let paperHandDark = Color.oklch(0.54, 0.10, 82)
    static let paperHandPivot = Color.oklch(0.60, 0.11, 84)

    // Aiguilles acier sur cadran clair (heure légale)
    static let steelLight = Color.oklch(0.50, 0.012, 250)
    static let steelDark = Color.oklch(0.34, 0.012, 250)
    static let steelEdge = Color.oklch(0.20, 0.015, 250)
    static let steelPivot = Color.oklch(0.42, 0.012, 250)

    static let paperGoldHands = HandColors(
        hourLight: paperHandLight, hourDark: paperHandDark,
        minuteLight: paperHandLight, minuteDark: paperHandDark,
        edge: handEdge, pivot: paperHandPivot)
    static let steelHands = HandColors(
        hourLight: steelLight, hourDark: steelDark,
        minuteLight: steelLight, minuteDark: steelDark,
        edge: steelEdge, pivot: steelPivot)

    static let all: [(name: String, color: Color)] = [
        ("pageBackground", pageBackgroundDefault), ("pageBlack", pageBlack),
        ("textMid", textMid), ("textDim", textDim), ("textFaint", textFaint),
        ("bezel", bezel), ("dialHigh", dialHigh), ("dialLow", dialLow),
        ("rule", rule), ("tickMinute", tickMinute), ("shadow", shadow),
        ("dialRuleDark", dialRuleDark),
        ("handHourLight", handHourLight), ("handHourDark", handHourDark),
        ("handMinuteLight", handMinuteLight), ("handMinuteDark", handMinuteDark),
        ("handEdge", handEdge),
        ("silverHourLight", silverHourLight), ("silverHourDark", silverHourDark),
        ("silverMinuteLight", silverMinuteLight), ("silverMinuteDark", silverMinuteDark),
        ("silverEdge", silverEdge), ("silverPivot", silverPivot),
        ("secondHandBlued", secondHandBlued), ("secondHandBluedBright", secondHandBluedBright),
        ("zoneGold", zoneGold), ("zoneCivil", zoneCivil), ("zoneNautical", zoneNautical),
        ("zoneAstronomical", zoneAstronomical), ("zoneNight", zoneNight),
        ("stripDay", stripDay), ("tickOnLight", tickOnLight), ("tickOnDark", tickOnDark),
        ("dayTint", dayTint), ("symbolMoon", symbolMoon),
        ("paperHigh", paperHigh), ("paperLow", paperLow), ("paperRule", paperRule),
        ("paperTickMinute", paperTickMinute), ("paperTickDay", paperTickDay),
        ("paperInk", paperInk), ("ringTrack", ringTrack),
        ("paperSun", paperSun), ("paperMoon", paperMoon),
        ("paperHandLight", paperHandLight), ("paperHandDark", paperHandDark),
        ("paperHandPivot", paperHandPivot),
        ("steelLight", steelLight), ("steelDark", steelDark),
        ("steelEdge", steelEdge), ("steelPivot", steelPivot),
        ("dateDiscPaper", dateDiscPaper), ("dateDiscDark", dateDiscDark),
        ("dateShadowPaper", dateShadowPaper), ("dateShadowDark", dateShadowDark),
        ("dateLipPaper", dateLipPaper), ("dateLipDark", dateLipDark)
    ]
}
