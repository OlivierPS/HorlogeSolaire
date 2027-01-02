//
//  SextantMetrics.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 01.01.2027.
//

import Foundation

/// Tous les réglages numériques du design Sextant, en unités du cadran (repère de 400 : centre en 0, le haut est en -y).
/// C’est ici, et seulement ici, qu’on règle la géométrie : `SextantDesign` n’a aucun nombre en dur. Les couleurs sont dans
/// `SextantLook`. Les deux lunettes (acier, dorée) partagent les mêmes nombres.
nonisolated struct SextantMetrics: Equatable, Sendable {

    // MARK: - Aiguilles

    /// Une aiguille « seringue » : une tige fine du moyeu à l’index, puis l’index, une capsule qui porte l’insert lumineux.
    struct Hand: Equatable, Sendable {
        /// Du pivot au début de l’index.
        var stemLength: Double
        /// Longueur de l’index (la pointe est à `stemLength + indexLength` du pivot).
        var indexLength: Double
        /// Facteur de largeur propre à cette aiguille (tige, corps et insert).
        var widthScale: Double = 1
        /// Longueur du raccord progressif entre la tige et le corps.
        var shoulderLength: Double = 3

        var length: Double { stemLength + indexLength }
    }

    var hour = Hand(stemLength: 32, indexLength: 64.1, widthScale: 1.15)
    var minute = Hand(stemLength: 35, indexLength: 109.9)
    /// Largeur de la tige et de l’index (les rayons des coins en découlent : la demi-largeur).
    var stemWidth = 3.6
    var indexWidth = 8.8
    /// L’insert lumineux : retrait aux deux bouts de l’index, et de chaque côté.
    var lumeEndInset = 4.7
    var lumeSideInset = 2.1
    /// Le moyeu et l’axe (le point noir).
    var hubRadius = 7.0
    var pinRadius = 2.0

    // MARK: - Lunette et fond

    /// Le disque extérieur (métal de la lunette), son filet de séparation, le cercle intérieur (centre et épaisseur) et le fond.
    var outerRadius		= 194.0 // 200.0
    var separatorRadius = 186.0
    var innerRingRadius = 178.0 // 180.5
    var innerRingWidth = 7.0
    var faceRadius = 177.0

    // Gold : surfaces indépendantes de la lunette Steel historique.
    var goldOuterRadius			= 200.0
    var goldTrackOuterRadius	= 194.0
    var goldFaceRadius			= 170.0	// 178.0
    var goldNightBezelOpacity	= 0.08

    // Gold : les points sont indépendants de la longueur des traits.
    var goldDotCenterRadius			= 181.0
    var goldDotRadius				= 7.0
    var goldDotRimWidth				= 1.0
    var goldTickOuterRadius			= 186.0	// 190.0
    var goldShortTickOuterRadius	= 186.0	// 188.0
    var goldTickInnerRadius			= 174.0	// 180.0
    var goldTickWidth				= 0.8

    // Gold : cœur peint en aplat, sertissage discret et presque éteint la nuit.
    /// Retrait radial de la peinture, en fraction du rayon extérieur du point.
    var goldDotPaintInsetRatio = 0.14
    var goldDotNightMetalOpacity = 0.08

    // Gold : relief doux de la peinture, sans halo ni ombre portée.
    var goldDotDayRelief = 0.12
    var goldDotNightRelief = 0.02
    /// Position du foyer lumineux en fraction du rayon peint.
    var goldDotLightX = -0.3
    var goldDotLightY = -0.35

    // MARK: - Graduations

    /// Les repères des minutes vont tous jusqu’à `tickInnerRadius` ; les minutes 1 et 4 de chaque intervalle de 5 minutes
    /// partent de `tickOuterRadius`, les minutes 2 et 3 de `shortTickOuterRadius`. Les points des 5 minutes occupent
    /// exactement la bande des minutes 1 et 4.
    var tickOuterRadius = 172.0
    var shortTickOuterRadius = 172.0
    var tickInnerRadius = 158.0
    var tickWidth = 1.2

    /// Le relief des points des 5 minutes : le foyer du reflet (décalage en fraction du rayon, vers le haut à gauche) et
    /// l’épaisseur du liseré sombre (0 : pas de liseré).
    var dotHighlightX = -0.3
    var dotHighlightY = -0.35
    var dotRimWidth = 0.6

    // MARK: - Date à segments

    /// La date en segments, comme sur un LCD : le jour de la semaine (2 lettres) et le quantième (2 chiffres), chacun dans un
    /// bloc posé sur le rayon d’une minute du cadran (6° par minute : 35 = 7 h, 25 = 5 h ; les valeurs fractionnaires sont
    /// admises), à `dateRadius` du pivot (le centre du bloc), le haut des caractères vers le centre.
    var weekdayMinute = 37.0
    var dateMinute = 25.0
    var dateRadius = 125.0
    /// La hauteur d’un caractère, et les proportions qui en découlent : largeur, épaisseur des segments, espace entre segments
    /// et espace entre caractères (en fraction de la hauteur). `dateSkew` incline les segments (0 : droits).
    var dateSize = 34.0
    var dateWidthRatio = 0.647
    var dateThicknessRatio = 0.135
    var dateGapRatio = 0.026
    var dateSpacingRatio = 0.147
    var dateSkew = 0.0
    /// L’opacité des segments éteints (0 : invisibles).
    var dateGhostOpacity = 0.0 //0.09

    /// Un quantième à un chiffre : dans la cellule de gauche (la plus proche du milieu du cadran), dans celle de droite
    /// (comme sur la montre d’origine), ou précédé d’un zéro.
    enum DateDigits: Equatable, Sendable { case leftAligned, rightAligned, zeroPadded }
    var dateDigits = DateDigits.rightAligned

    // MARK: - Heure en chiffres

    /// Sans date, avec les secondes en chiffres (heure légale) : l’heure s’affiche en trois groupes de deux chiffres, heures,
    /// minutes et secondes, sur les rayons de `weekdayMinute` (7 h), de 6 h (fixe) et de `dateMinute` (5 h). Le
    /// séparateur entre les heures et les minutes : deux points ou, comme sur la montre d’origine, un point. Les heures sont
    /// sur 24 h (sinon sur 12 h), sans zéro en tête.
    enum TimeSeparator: Equatable, Sendable { case colon, dot }
    var timeSeparator = TimeSeparator.dot
    var timeIs24Hour = true

    // MARK: - Mouvement

    /// Le pas des aiguilles des heures et des minutes, en secondes de l’heure affichée : l’aiguille des minutes avance de
    /// 3° toutes les 30 secondes, comme sur la montre d’origine, quel que soit le type d’heure. 0 ou 1 : mouvement
    /// continu (une fois par seconde).
    var handStepSeconds = 30.0

    // MARK: - Trotteuse

    /// La trotteuse (une vue à part, dessinée d’après `SextantDesign.secondHandShape`) : un trait fin, droit, sans contrepoids,
    /// avec sa queue derrière le pivot, un capuchon au pivot et l’axe noir (`pinRadius`, comme les aiguilles).
    var secondTip =         150.0 // 168.0
    var secondTail =        18.0 //36.0
    var secondWidth =       1.0
    var secondCapRadius =   3.2

    // MARK: - Anneau du ciel et symbole

    /// L’anneau du ciel : un liseré fin (rayon, épaisseur), dont l’opacité est multipliée par `nightRingDimming` la nuit.
    /// `ringSeparatorHalfLength` : demi-longueur des traits de « Differentiate Without Color ».
    var ringRadius = 175.0 // 154.0
    var ringWidth = 2.4
    var nightRingDimming = 0.5
    var ringSeparatorHalfLength = 5.0
    /// Le symbole jour/nuit : son centre est à cette hauteur sous le pivot.
    var symbolY = 82.0 // 80.0

    // MARK: - Nuit

    /// Le halo des deux inserts lumineux des aiguilles : de combien il déborde de l’insert (unités du cadran), sa force
    /// (0 à 1, à l’insert) et son nombre de paliers. Les points n’ont pas de halo.
    var lumeGlowSpread = 4.0
    var lumeGlowOpacity = 0.45
    var lumeGlowSteps = 4

    var dotRadius: Double { (tickOuterRadius - tickInnerRadius) / 2 }
    var dotCenterRadius: Double { (tickOuterRadius + tickInnerRadius) / 2 }

    static let standard: SextantMetrics = {
        var m = SextantMetrics()
        m.hour = Hand(stemLength: 21.5, indexLength: 68.5, widthScale: 1.1, shoulderLength: 5.5)
        m.minute = Hand(stemLength: 21, indexLength: 134.5, widthScale: 1, shoulderLength: 5.5)
        m.indexWidth = 11
        m.lumeEndInset = 3.8
        m.lumeSideInset = 2.3
        m.goldDotRimWidth = 1.15
        m.goldDotDayRelief = 0.35
        m.goldTickWidth = 1.2
        m.secondTip = 157.5
        m.secondTail = 0
        m.secondWidth = 1.3
        m.ringRadius = 191.5
        m.ringWidth = 3.8
        return m
    }()
}
