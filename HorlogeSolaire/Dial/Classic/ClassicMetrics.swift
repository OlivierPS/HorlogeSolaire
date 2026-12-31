//
//  ClassicMetrics.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI

/// Quels chiffres d’un cadran de 24 h sont agrandis.
nonisolated enum NumeralEmphasis: Equatable, Sendable {
    /// Tous les chiffres à la même taille.
    case none
    /// 0 (24), 3, 6, 9, 12, 15, 18, 21.
    case everyThreeHours
    /// Heures paires : elles tombent sur les repères de 5 minutes de la piste des minutes.
    case evenHours

    func isMajor(hour: Int) -> Bool {
        switch self {
        case .none: false
        case .everyThreeHours: hour % 3 == 0
        case .evenHours: hour % 2 == 0
        }
    }
}

/// Tous les nombres du dessin de Classic, en unités du cadran (repère de 400 : le rayon du cadran est 200). Aucun nombre de
/// dessin ne se trouve dans `ClassicDesign` : une variante de Classic est une autre valeur de cette structure.
///
/// Les repères de graduation (« index ») sont de quatre familles, de `tickOuterRadius` jusqu’à leur rayon intérieur :
/// l’heure (une valeur par tour de cadran), les 5 minutes (piste des minutes d’un 24 h à deux aiguilles : c’est l’index
/// d’heure de cette échelle), la demi-heure (quand il y a un nombre pair de graduations par heure) et la minute.
nonisolated struct ClassicMetrics: Equatable, Sendable {

    /// Un repère de graduation : jusqu’où il descend vers le centre, et son épaisseur.
    struct Index: Equatable, Sendable {
        var innerRadius: Double
        var width: Double
    }

    // MARK: Lunette, fond et filets

    /// Le disque de la lunette (sombre), son liseré doré et le fond.
    var bezelRadius = 192.0
    var rimRadius = 190.0
    var rimWidth = 2.0
    var faceRadius = 184.0
    /// Les filets qui encadrent l’anneau et les graduations ; retirés sur les cadrans de 24 h sauf `showsRulesOn24Hour`.
    var ruleOuterRadius = 180.0
    var ruleInnerRadius = 166.0
    var ruleWidth = 0.8
    var showsRulesOn24Hour = false

    // MARK: Anneau du ciel

    var ringRadius = 173.0
    var ringWidth = 12.0

    // MARK: Index

    var tickOuterRadius = 178.0
    /// L’index d’heure d’un cadran de 12 h, d’un cadran de 24 h à une aiguille, et le repère de 5 minutes de la piste des
    /// minutes d’un cadran de 24 h à deux aiguilles.
    var hour12 = Index(innerRadius: 148, width: 4)
    var hour24 = Index(innerRadius: 148, width: 2.5)
    var fiveMinute = Index(innerRadius: 148, width: 3)
    var half = Index(innerRadius: 161, width: 1.2)
    var minute = Index(innerRadius: 168, width: 1.2)

    // MARK: Chiffres

    /// Les chiffres romains (latin) : rayon et corps sur 12 h, puis sur 24 h (jour, puis nuit).
    var numeralRadius12 = 126.0
    var numeralRadius24 = 130.0
    var numeralSize12 = 19.0
    var numeralSizeDay24 = 14.0
    var numeralSizeNight24 = 12.0
    /// Les heures 1 à 24 d’un solaire de 24 h : rayon, corps des chiffres agrandis, ordinaires et sans emphase.
    var hourNumeralRadius = 128.0
    var hourNumeralMajorSize = 15.0
    var hourNumeralMinorSize = 12.0
    var hourNumeralFlatSize = 13.0
    /// Les chiffres agrandis d’un solaire de 24 h à une aiguille, puis à deux aiguilles.
    var oneHandNumerals: NumeralEmphasis = .everyThreeHours
    var twoHandsNumerals: NumeralEmphasis = .none

    // MARK: Fenêtres de date

    /// Le quantième à 3 h et le jour de la semaine à sa gauche : ouvertures de montre, sans bord.
    var dateWindow = CGRect(x: 100, y: -13, width: 40, height: 26)
    var weekdayWindow = CGRect(x: 50, y: -13, width: 46, height: 26)
    var windowCornerRadius = 2.5
    var dateFontSize = 18.0
    var weekdayFontSize = 14.0
    /// L’ombre portée par la découpe (en haut et à gauche) et le filet éclairé (en bas et à droite).
    var windowTopDepth = 7.0
    var windowLeftDepth = 5.0
    var windowLip = 0.9

    // MARK: Symbole et pivot

    /// Le symbole jour/nuit, à cette hauteur sous le centre.
    var symbolY = 92.0
    var pivotRadius = 8.0
    var pinRadius = 3.0

    static let standard = ClassicMetrics()
}
