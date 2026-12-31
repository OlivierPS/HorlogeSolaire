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

/// Un design de cadran : la manière de dessiner ce que montre un `DialRenderModel`. Le quoi et le quand
/// (l’état, l’anneau du ciel, les indications) restent des données ; le design ne fait que les dessiner.
nonisolated protocol DialDesign: Sendable {
    /// Identifiant stable à vie (`ClockSlot.designID`, champ `reference` des préréglages).
    var id: String { get }
    /// Le nom du design dans le sélecteur du panneau Look (clé de localisation).
    var title: LocalizedStringKey { get }
    var capabilities: DialCapabilities { get }
    /// Les jeux d’aiguilles du design, dans l’ordre du menu ; le premier est celui par défaut.
    var handSets: [DialHandSet] { get }
    /// Le thème de couleurs pour l’indicateur jour/nuit choisi et la phase du jour (nil : sans latitude, jour supposé).
    func theme(dayNight: DayNightStyle, isDaytime: Bool?) -> DialTheme
    func draw(into context: inout GraphicsContext, model: DialRenderModel)
}

nonisolated extension DialDesign {
    /// Le jeu d’aiguilles par défaut : le premier.
    var defaultHandsID: String { handSets.first?.id ?? "" }

    /// L’identifiant du slot s’il désigne un jeu du design, sinon le jeu par défaut (nil, vide ou inconnu).
    func resolvedHandsID(_ handsID: String?) -> String {
        if let handsID, handSets.contains(where: { $0.id == handsID }) { return handsID }
        return defaultHandsID
    }
}

/// Le catalogue des designs. Léger : un manifeste en mémoire ; un design qui aurait des ressources lourdes
/// (images) les chargerait à la demande, pas ici.
nonisolated enum DialDesignCatalog {
    static let designs: [any DialDesign] = [ClassicDesign(style: .light), ClassicDesign(style: .dark)]

    /// Le design de repli : celui d’un identifiant inconnu, et le défaut d’un nouveau slot.
    static let fallbackID = ClockSlot.defaultDesignID

    /// Le design d’un identifiant ; un identifiant inconnu donne le design par défaut.
    static func design(id: String) -> any DialDesign {
        designs.first { $0.id == id } ?? designs.first { $0.id == fallbackID } ?? designs[0]
    }

    /// Le design par défaut d’un type d’heure : le design par défaut s’il le supporte, sinon le premier
    /// du catalogue qui le supporte, sinon le design par défaut quand même.
    static func defaultDesignID(for timeType: TimeType, cycleHours: CycleHours = .twelve) -> String {
        if design(id: fallbackID).capabilities.supports(timeType, cycleHours: cycleHours) { return fallbackID }
        return designs.first { $0.capabilities.supports(timeType, cycleHours: cycleHours) }?.id ?? fallbackID
    }

    /// Les identifiants des designs qui savent afficher ce type d’heure sur ce tour de cadran, dans l’ordre du catalogue.
    static func designIDs(supporting timeType: TimeType, cycleHours: CycleHours) -> [String] {
        designs.filter { $0.capabilities.supports(timeType, cycleHours: cycleHours) }.map { $0.id }
    }
}
