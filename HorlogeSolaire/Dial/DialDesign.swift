//
//  DialDesign.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import SolarCore

/// Un jeu d’aiguilles d’un design. L’identifiant est celui de `ClockSlot.handsID` : stable à vie.
nonisolated struct DialHandSet: Identifiable, Sendable {
    let id: String
    let title: LocalizedStringResource
}

/// Les familles de designs : des designs qui partagent une identité et du code de dessin (Classic, par exemple, en
/// compte plusieurs : clair, foncé, pour les heures normales et pour les heures latines). Identifiants stables à vie.
nonisolated enum DialFamily {
    static let classic = "classic"
    static let noon = "noon"
    static let noonGlass = "noonglass"
    static let sextantSteel = "sextantsteel"
    static let sextantGold = "sextantgold"
}

/// La teinte d’un design au sein de sa famille. Quand un design ne sait pas afficher un type d’heure, son « frère » de
/// même teinte dans la même famille le remplace : Classic Dark donne Classic Latin Dark, et non Classic Latin.
nonisolated enum DialTone {
    static let light = "light"
    static let dark = "dark"
}

/// Un design de cadran : la manière de dessiner ce que montre un `DialRenderModel`. Le quoi et le quand
/// (l’état, l’anneau du ciel, les indications) restent des données ; le design ne fait que les dessiner.
nonisolated protocol DialDesign: Sendable {
    /// Identifiant stable à vie (`ClockSlot.designID`, champ `reference` des préréglages).
    var id: String { get }
    /// La famille du design (`DialFamily`).
    var familyID: String { get }
    /// Sa teinte au sein de la famille (`DialTone`).
    var toneID: String { get }
    /// Le nom du design dans le sélecteur du panneau Look (clé de localisation).
    var title: LocalizedStringResource { get }
    var capabilities: DialCapabilities { get }
    /// Les jeux d’aiguilles du design, dans l’ordre du menu ; le premier est celui par défaut.
    var handSets: [DialHandSet] { get }
    /// La couleur de la trotteuse pour la variante dessinée (lue seulement si `capabilities.hasSecondHand`).
    func secondHandColor(variant: DialVariant) -> Color
    /// La forme de la trotteuse (lue seulement si `capabilities.hasSecondHand`) : `SecondHandShape.standard` par défaut.
    func secondHandShape(variant: DialVariant) -> SecondHandShape
    func draw(into context: inout GraphicsContext, model: DialRenderModel)
}

nonisolated extension DialDesign {
    func secondHandShape(variant: DialVariant) -> SecondHandShape { .standard }

    /// Le jeu d’aiguilles par défaut : le premier.
    var defaultHandsID: String { handSets.first?.id ?? "" }

    /// L’identifiant du slot s’il désigne un jeu du design, sinon le jeu par défaut (nil, vide ou inconnu).
    func resolvedHandsID(_ handsID: String?) -> String {
        if let handsID, handSets.contains(where: { $0.id == handsID }) { return handsID }
        return defaultHandsID
    }
}

/// Ce que montre un slot, d’après ses choix enregistrés : le design et le tour de cadran. Les choix enregistrés ne sont
/// jamais modifiés par la résolution : l’utilisateur qui revient à un type d’heure ou à un design qui les permet les retrouve.
nonisolated struct DialResolution: Equatable, Sendable {
    let designID: String
    let cycleHours: CycleHours
}

/// Le catalogue des designs. Léger : un manifeste en mémoire ; un design qui aurait des ressources lourdes
/// (images) les chargerait à la demande, pas ici.
nonisolated enum DialDesignCatalog {
    static let designs: [any DialDesign] = [
        ClassicDesign(style: .light), ClassicDesign(style: .dark),
        ClassicDesign(style: .light, hourSystem: .latin), ClassicDesign(style: .dark, hourSystem: .latin),
        NoonDesign(), NoonDesign(kind: .glass),
        SextantDesign(bezel: .steel), SextantDesign(bezel: .gold)
    ]

    /// Le design de repli : celui d’un identifiant inconnu, et le défaut d’un nouveau slot.
    static let fallbackID = ClockSlot.defaultDesignID

    /// Le design d’un identifiant ; un identifiant inconnu donne le design par défaut.
    static func design(id: String, in catalog: [any DialDesign] = DialDesignCatalog.designs) -> any DialDesign {
        catalog.first { $0.id == id } ?? catalog.first { $0.id == fallbackID } ?? catalog[0]
    }

    /// Le design par défaut d’un type d’heure : le design par défaut s’il le supporte, sinon le premier
    /// du catalogue qui le supporte, sinon le design par défaut quand même.
    static func defaultDesignID(for timeType: TimeType, cycleHours: CycleHours = .twelve,
                                in catalog: [any DialDesign] = DialDesignCatalog.designs) -> String {
        if design(id: fallbackID, in: catalog).capabilities.supports(timeType, cycleHours: cycleHours) { return fallbackID }
        return catalog.first { $0.capabilities.supports(timeType, cycleHours: cycleHours) }?.id ?? fallbackID
    }

    /// Le design qui s’affiche pour un design enregistré, d’après le type d’heure seul (le tour de cadran s’adapte ensuite
    /// au design). Le design lui-même, s’il sait afficher ce type ; sinon, dans sa famille, le design de même teinte qui le
    /// sait, puis un autre de la famille ; sinon, hors de la famille, un design de même teinte qui le sait (le design par défaut du type s’il l’est), à défaut le design par défaut du type. Un identifiant inconnu se résout d’abord au
    /// design par défaut.
    static func effectiveID(for designID: String, timeType: TimeType,
                            in catalog: [any DialDesign] = DialDesignCatalog.designs) -> String {
        let stored = design(id: designID, in: catalog)
        if stored.capabilities.timeTypes.contains(timeType) { return stored.id }
        let relatives = catalog.filter {
            $0.familyID == stored.familyID && $0.capabilities.timeTypes.contains(timeType)
        }
        if let relative = relatives.first(where: { $0.toneID == stored.toneID }) ?? relatives.first {
            return relative.id
        }
        let fallback = defaultDesignID(for: timeType, in: catalog)
        if design(id: fallback, in: catalog).toneID == stored.toneID { return fallback }
        return catalog.first { $0.toneID == stored.toneID && $0.capabilities.timeTypes.contains(timeType) }?.id ?? fallback
    }

    /// Ce que montre un slot : le design qui s’affiche (`effectiveID`) et le tour de cadran enregistré s’il sait le dessiner
    /// pour ce type d’heure, sinon le premier tour que le design sait dessiner (12 h avant 24 h). Le type d’heure est un choix
    /// de sens : il ne change jamais. La fonction est pure, donc légère à appeler chaque fois qu’on relit les réglages.
    static func resolve(designID: String, timeType: TimeType, cycleHours: CycleHours,
                        in catalog: [any DialDesign] = DialDesignCatalog.designs) -> DialResolution {
        let id = effectiveID(for: designID, timeType: timeType, in: catalog)
        let capabilities = design(id: id, in: catalog).capabilities
        if capabilities.supports(timeType, cycleHours: cycleHours) {
            return DialResolution(designID: id, cycleHours: cycleHours)
        }
        let shown = CycleHours.allCases.first { capabilities.supports(timeType, cycleHours: $0) } ?? cycleHours
        return DialResolution(designID: id, cycleHours: shown)
    }

    /// Les identifiants des designs qui savent afficher ce type d’heure sur ce tour de cadran, dans l’ordre du catalogue.
    static func designIDs(supporting timeType: TimeType, cycleHours: CycleHours) -> [String] {
        designs.filter { $0.capabilities.supports(timeType, cycleHours: cycleHours) }.map { $0.id }
    }
}

nonisolated extension ClockSlot {
    /// Le design que montre le slot : son design enregistré, ou celui qui le remplace quand il ne sait pas afficher son type
    /// d’heure (`DialDesignCatalog.effectiveID`). Le design enregistré (`designID`) n’est jamais modifié.
    var shownDesignID: String {
        DialDesignCatalog.effectiveID(for: designID, timeType: timeType)
    }
}
