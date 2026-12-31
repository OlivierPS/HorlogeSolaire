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

/// Les couleurs de l’interface, des zones du ciel et de ce que partagent plusieurs designs. Celles du cadran de Classic sont
/// dans `ClassicLook`, celles de Noon dans `NoonLook`.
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

    // Interface : cadre, filets, ombre, fond du bandeau et de l’aiguille des secondes
    static let bezel = Color.oklch(0.125, 0.020, 262)
    static let dialLowRGB = OKLCH.srgb(lightness: 0.165, chroma: 0.030, hue: 260)
    static let dialLow = Color(srgb: dialLowRGB)
    static let rule = Color.oklch(0.366, 0.015, 260)
    static let shadow = Color.oklch(0, 0, 0)

    // Aiguilles dorées (utilisées par Noon)
    static let handHourLight = Color.oklch(0.926, 0.041, 90)
    static let handHourDark = Color.oklch(0.721, 0.070, 85)
    static let handMinuteLight = Color.oklch(0.873, 0.071, 87)
    static let handMinuteDark = Color.oklch(0.657, 0.082, 84)
    static let handEdge = Color.oklch(0.257, 0.024, 77)

    // Ciel (opaques : la valeur OKLCH est la couleur affichée)
    static let zoneGold = Color.oklch(0.86, 0.10, 85)
    static let zoneCivil = Color.oklch(0.80, 0.10, 245)
    static let zoneNautical = Color.oklch(0.64, 0.15, 255)
    static let zoneAstronomical = Color.oklch(0.47, 0.15, 265)
    static let zoneNight = Color.oklch(0.32, 0.09, 272)
    static let stripDay = Color.oklch(0.95, 0.02, 95)

    // Indication jour/nuit
    static let symbolMoon = Color.oklch(0.88, 0.03, 255)

    static let all: [(name: String, color: Color)] = [
        ("pageBackground", pageBackgroundDefault), ("pageBlack", pageBlack),
        ("ivory", ivory), ("gold", gold),
        ("textMid", textMid), ("textDim", textDim), ("textFaint", textFaint),
        ("bezel", bezel), ("dialLow", dialLow), ("rule", rule), ("shadow", shadow),
        ("handHourLight", handHourLight), ("handHourDark", handHourDark),
        ("handMinuteLight", handMinuteLight), ("handMinuteDark", handMinuteDark),
        ("handEdge", handEdge),
        ("zoneGold", zoneGold), ("zoneCivil", zoneCivil), ("zoneNautical", zoneNautical),
        ("zoneAstronomical", zoneAstronomical), ("zoneNight", zoneNight),
        ("stripDay", stripDay), ("symbolMoon", symbolMoon)
    ]
}
