//
//  DialLook.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import Foundation
import SolarCore

extension DialKind {
    /// Groupe de réglages. Chaque cadran a le sien ; le cadran latin a le sien (`latin`).
    var settingsGroup: String {
        switch self {
        case .latin:
            "latin"
        default:
            rawValue
        }
    }
}

/// Apparence propre à un cadran (un jeu par groupe de cadrans). « Night begins at » et
/// « Black background » restent globaux (voir `PrefKey.night` et `PrefKey.blackBackground`).
struct DialLook: Equatable {
    var handStyle: HandStyle
    var dialBackground: DialBackground
    var dayNight: DayNightStyle
    var ringMode: RingMode
    var showGoldenHour: Bool
    /// Durée d’un tour de cadran : 12 h ou 24 h.
    var cycleHours: CycleHours
    /// Position de l’origine de l’échelle (Top ou Bottom), là où c’est un choix
    /// (voir `DialKind.allowsZeroPositionChoice`).
    var zeroPosition: ZeroPosition
    /// Deux aiguilles sur un solaire de 24 h (voir `DialKind.allowsTwoHandsChoice`).
    var twoHands: Bool

    /// Options de mise en page transmises au calcul (voir `PlaceRecord.input`).
    func layout(for dial: DialKind) -> DialLayout {
        DialLayout(cycleHours: cycleHours,
                   zeroPosition: dial.allowsZeroPositionChoice(cycleHours: cycleHours) ? zeroPosition : nil,
                   minuteHand: dial.allowsTwoHandsChoice(cycleHours: cycleHours) && twoHands)
    }

    /// Clé UserDefaults d’un réglage pour ce cadran, par exemple « clock.handStyle.legal ».
    static func key(_ base: String, for dial: DialKind) -> String {
        "\(base).\(dial.settingsGroup)"
    }

    /// Réglages enregistrés pour ce cadran. À défaut, la valeur globale d’avant (anciennes clés),
    /// sinon la valeur par défaut : aucun réglage existant n’est perdu.
    static func stored(for dial: DialKind) -> DialLook {
        DialLook(
            handStyle: value(PrefKey.handStyle, for: dial, fallback: .dauphine),
            dialBackground: value(PrefKey.dialBackground, for: dial, fallback: PrefDefault.dialBackground),
            dayNight: value(PrefKey.dayNight, for: dial, fallback: PrefDefault.dayNight),
            ringMode: value(PrefKey.ringMode, for: dial, fallback: .near),
            showGoldenHour: flag(PrefKey.showGoldenHour, for: dial, fallback: true),
            cycleHours: value(PrefKey.cycleHours, for: dial, fallback: .twelve),
            zeroPosition: value(PrefKey.zeroPosition, for: dial, fallback: .bottom),
            twoHands: flag(PrefKey.twoHands, for: dial, fallback: false))
    }

    /// Réglages du dernier cadran affiché (au lancement).
    static func forSavedDial() -> DialLook {
        let saved = DialKind(rawValue: UserDefaults.standard.string(forKey: PrefKey.dial) ?? "") ?? .trueSolar
        return stored(for: saved)
    }

    private static func value<T: RawRepresentable>(_ base: String, for dial: DialKind, fallback: T) -> T {
        let defaults = UserDefaults.standard
        for candidate in [key(base, for: dial), base] {
            if let raw = defaults.object(forKey: candidate) as? T.RawValue, let value = T(rawValue: raw) {
                return value
            }
        }
        return fallback
    }

    private static func flag(_ base: String, for dial: DialKind, fallback: Bool) -> Bool {
        let defaults = UserDefaults.standard
        for candidate in [key(base, for: dial), base] {
            if let value = defaults.object(forKey: candidate) as? Bool { return value }
        }
        return fallback
    }
}
