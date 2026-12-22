//
//  DialDisplay.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 18.12.2026.
//


import Foundation
import SolarCore

/// Informations complémentaires affichées sous un cadran. Un jeu de réglages par cadran.
struct DialDisplay: OptionSet, Hashable {
    let rawValue: Int

    static let description = DialDisplay(rawValue: 1 << 0)
    static let readout     = DialDisplay(rawValue: 1 << 1)
    static let legalTime   = DialDisplay(rawValue: 1 << 2)
    static let condition   = DialDisplay(rawValue: 1 << 3)
    static let place       = DialDisplay(rawValue: 1 << 4)
    static let skyStrip    = DialDisplay(rawValue: 1 << 5)
    static let secondHand  = DialDisplay(rawValue: 1 << 6)
    /// Bit inversé : absent = quantième affiché. Les jeux déjà enregistrés l’affichent donc sans migration.
    static let dateHidden  = DialDisplay(rawValue: 1 << 7)
    /// Bit inversé : absent = nom de l’heure latine affiché. Les jeux déjà enregistrés le montrent donc sans migration.
    static let latinNameHidden = DialDisplay(rawValue: 1 << 8)

    /// Clé UserDefaults propre au cadran. Les quatre variantes latines partagent le même jeu.
    static func key(for dial: DialKind) -> String {
        "display.options.\(dial.settingsGroup)"
    }

    /// Réglages d’un premier lancement (aucun réglage antérieur).
    /// Le lieu et l’heure légale expliquent d’emblée le point de départ (Greenwich) ;
    /// la lecture numérique aide à déchiffrer les heures latines.
    static func firstLaunch(for dial: DialKind) -> DialDisplay {
        var options: DialDisplay = [.place, .legalTime, .condition, .secondHand]
        switch dial {
        case .latinIndexZeroBottom, .latinIndexZeroTop,
             .latinTwoHandsZeroBottom, .latinTwoHandsZeroTop:
            options.insert(.readout)
        default:
            break
        }
        return options
    }

    /// Vrai si d’anciens réglages globaux existent encore (versions de développement).
    private static var hasLegacySettings: Bool {
        let d = UserDefaults.standard
        let keys = [DisplayKey.showDescription, DisplayKey.showReadout, DisplayKey.showLegalTime,
                    DisplayKey.showCondition, DisplayKey.showPlace, DisplayKey.showSkyStrip,
                    DisplayKey.showSecondHand]
        return keys.contains { d.object(forKey: $0) != nil }
    }

    /// Valeur initiale d’un cadran jamais configuré, quand d’anciens réglages globaux existent : les reprend.
    static func migrated() -> DialDisplay {
        let d = UserDefaults.standard
        var o: DialDisplay = []
        if d.bool(forKey: DisplayKey.showDescription) { o.insert(.description) }
        if d.bool(forKey: DisplayKey.showReadout) { o.insert(.readout) }
        if d.bool(forKey: DisplayKey.showLegalTime) { o.insert(.legalTime) }
        if d.bool(forKey: DisplayKey.showCondition) { o.insert(.condition) }
        if d.bool(forKey: DisplayKey.showPlace) { o.insert(.place) }
        if d.bool(forKey: DisplayKey.showSkyStrip) { o.insert(.skyStrip) }
        if d.object(forKey: DisplayKey.showSecondHand) as? Bool ?? true { o.insert(.secondHand) }
        return o
    }

    /// Valeur enregistrée pour ce cadran. À défaut : les anciens réglages globaux s’il y en a,
    /// sinon les réglages du premier lancement.
    static func stored(for dial: DialKind) -> DialDisplay {
        let key = key(for: dial)
        guard UserDefaults.standard.object(forKey: key) != nil else {
            return hasLegacySettings ? migrated() : firstLaunch(for: dial)
        }
        return DialDisplay(rawValue: UserDefaults.standard.integer(forKey: key))
    }
}

extension DialKind {
    /// Vrai pour les cadrans qui peuvent afficher une heure latine.
    var isLatin: Bool {
        switch self {
        case .latinIndexZeroBottom, .latinIndexZeroTop,
             .latinTwoHandsZeroBottom, .latinTwoHandsZeroTop:
            true
        default:
            false
        }
    }
}
