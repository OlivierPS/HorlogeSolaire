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
    /// Jour de la semaine : fenêtre à gauche du quantième (cadrans non latins).
    /// Les bits 10 à 12 portent le format de la ligne de date sous le cadran (`dateLine` ; 0 = pas de ligne).
    static let weekday = DialDisplay(rawValue: 1 << 9)
    /// Les secondes dans la lecture de l’heure (HH:mm:ss), pour l’heure légale seulement : c’est la seule dont les
    /// secondes sont exactes. Ignoré pour les autres types d’heure. Éteint par défaut. Bit 13 : les bits 10 à 12
    /// portent la ligne de date.
    static let readoutSeconds = DialDisplay(rawValue: 1 << 13)
    /// Les secondes dans l’heure légale en texte (la ligne sous la lecture, réglage « Legal time »), sous un cadran
    /// qui n’est pas légal. Indépendant de `readoutSeconds`. Éteint par défaut. Bit 14.
    static let legalTimeSeconds = DialDisplay(rawValue: 1 << 14)
    /// L’heure solaire vraie en texte (la ligne sous la lecture), sous un cadran légal seulement. Distinct de
    /// `legalTime` : ce bit est allumé par défaut pour tous les types d’heure (`firstLaunch`) mais ignoré sur un cadran
    /// légal, et le réutiliser aurait montré l’heure solaire sous chaque cadran légal. Éteint par défaut. Bit 15.
    static let solarTime = DialDisplay(rawValue: 1 << 15)

    /// Base de la clé UserDefaults des indications : « display.options.<suffixe> ».
    static let keyBase = "display.options"

    /// Clé UserDefaults propre au type d’heure (un jeu par type d’heure).
    static func key(for dial: TimeType) -> String {
        "\(keyBase).\(dial.settingsGroup)"
    }

    /// Clé UserDefaults des indications d’un slot : « display.options.<identifiant du slot> ».
    static func key(for slot: ClockSlot) -> String {
        SlotSettingsKeys.key(keyBase, suffix: slot.id)
    }

    /// Réglages d’un premier lancement (aucun réglage antérieur).
    /// Le lieu et l’heure légale expliquent d’emblée le point de départ (Greenwich) ;
    /// la lecture numérique aide à déchiffrer les heures latines.
    static func firstLaunch(for dial: TimeType) -> DialDisplay {
        var options: DialDisplay = [.place, .legalTime, .condition, .secondHand]
        switch dial {
        case .latin:
            options.insert(.readout)
            options.dateLine = .weekdayDayMonth
        default:
            break
        }
        return options
    }

    /// Vrai si d’anciens réglages globaux existent encore (versions de développement).
    static func hasLegacySettings(in defaults: UserDefaults = .standard) -> Bool {
        let keys = [DisplayKey.showDescription, DisplayKey.showReadout, DisplayKey.showLegalTime,
                    DisplayKey.showCondition, DisplayKey.showPlace, DisplayKey.showSkyStrip,
                    DisplayKey.showSecondHand]
        return keys.contains { defaults.object(forKey: $0) != nil }
    }

    /// Valeur initiale d’un cadran jamais configuré, quand d’anciens réglages globaux existent : les reprend.
    static func migrated(in defaults: UserDefaults = .standard) -> DialDisplay {
        var o: DialDisplay = []
        if defaults.bool(forKey: DisplayKey.showDescription) { o.insert(.description) }
        if defaults.bool(forKey: DisplayKey.showReadout) { o.insert(.readout) }
        if defaults.bool(forKey: DisplayKey.showLegalTime) { o.insert(.legalTime) }
        if defaults.bool(forKey: DisplayKey.showCondition) { o.insert(.condition) }
        if defaults.bool(forKey: DisplayKey.showPlace) { o.insert(.place) }
        if defaults.bool(forKey: DisplayKey.showSkyStrip) { o.insert(.skyStrip) }
        if defaults.object(forKey: DisplayKey.showSecondHand) as? Bool ?? true { o.insert(.secondHand) }
        return o
    }

    /// Valeur enregistrée pour un slot. À défaut, les réglages du premier lancement de son type d’heure.
    /// Aucun repli sur les anciens réglages : la migration vers les slots les a copiés sous les clés du slot.
    static func stored(for slot: ClockSlot, defaults: UserDefaults = .standard) -> DialDisplay {
        let storedKey = key(for: slot)
        guard defaults.object(forKey: storedKey) != nil else { return firstLaunch(for: slot.timeType) }
        return DialDisplay(rawValue: defaults.integer(forKey: storedKey))
    }

    /// Valeur enregistrée pour ce type d’heure. À défaut : les anciens réglages globaux s’il y en a,
    /// sinon les réglages du premier lancement. `defaults` permet de tester avec des préférences isolées.
    static func stored(for dial: TimeType, defaults: UserDefaults = .standard) -> DialDisplay {
        let storedKey = key(for: dial)
        guard defaults.object(forKey: storedKey) != nil else {
            return hasLegacySettings(in: defaults) ? migrated(in: defaults) : firstLaunch(for: dial)
        }
        return DialDisplay(rawValue: defaults.integer(forKey: storedKey))
    }
}

extension DialDisplay {
    private static let dateLineShift = 10

    /// Format de la ligne de date sous le cadran, dans les bits 10 à 12 (0 = pas de ligne).
    var dateLine: DateLineFormat {
        get { DateLineFormat(rawValue: (rawValue >> Self.dateLineShift) & 0b111) ?? .off }
        set {
            let cleared = rawValue & ~(0b111 << Self.dateLineShift)
            self = DialDisplay(rawValue: cleared | (newValue.rawValue << Self.dateLineShift))
        }
    }
}

extension TimeType {
    /// Vrai pour les cadrans qui peuvent afficher une heure latine.
    var isLatin: Bool { self == .latin }
}
