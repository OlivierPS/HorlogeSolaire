//
//  DialLook.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import Foundation
import SolarCore

extension TimeType {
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

/// Apparence propre à un cadran (un jeu par groupe de cadrans). « Black background » reste global
/// (voir `PrefKey.blackBackground`).
struct DialLook: Equatable {
    var handStyle: HandStyle
    var dialBackground: DialBackground
    var dayNight: DayNightStyle
    /// Durée d’un tour de cadran : 12 h ou 24 h.
    var cycleHours: CycleHours
    /// Position de l’origine de l’échelle (Top ou Bottom), là où c’est un choix
    /// (voir `TimeType.allowsZeroPositionChoice`).
    var zeroPosition: ZeroPosition
    /// Deux aiguilles sur un solaire de 24 h (voir `TimeType.allowsTwoHandsChoice`).
    var twoHands: Bool
    /// Anneau du ciel : mode, fondu, heure dorée, crépuscule le plus sombre (clés `ring.*.<cadran>`).
    var ring: SkyRingConfig = .standard
    /// Début de la nuit pour l’indicateur jour/nuit (clé `night.startsAt.<cadran>`).
    var nightStart: NightStart = .sunriseSunset

    /// Options de mise en page transmises au calcul (voir `PlaceRecord.input`).
    func layout(for dial: TimeType) -> DialLayout {
        DialLayout(cycleHours: cycleHours,
                   zeroPosition: dial.allowsZeroPositionChoice(cycleHours: cycleHours) ? zeroPosition : nil,
                   minuteHand: dial.allowsTwoHandsChoice(cycleHours: cycleHours) && twoHands)
    }

    /// Clé UserDefaults d’un réglage pour ce cadran, par exemple « clock.handStyle.legal ».
    static func key(_ base: String, for dial: TimeType) -> String {
        "\(base).\(dial.settingsGroup)"
    }

    /// Réglages enregistrés pour ce cadran. À défaut, la valeur globale d’avant (anciennes clés),
    /// sinon la valeur par défaut : aucun réglage existant n’est perdu.
    /// `defaults` permet de tester avec des préférences isolées ; par défaut, les vraies.
    static func stored(for dial: TimeType, defaults: UserDefaults = .standard) -> DialLook {
        let standard = SkyRingConfig.standard
        return DialLook(
            handStyle: value(PrefKey.handStyle, for: dial, in: defaults, fallback: .dauphine),
            dialBackground: value(PrefKey.dialBackground, for: dial, in: defaults,
                                  fallback: PrefDefault.dialBackground),
            dayNight: value(PrefKey.dayNight, for: dial, in: defaults, fallback: PrefDefault.dayNight),
            cycleHours: value(PrefKey.cycleHours, for: dial, in: defaults, fallback: .twelve),
            zeroPosition: value(PrefKey.zeroPosition, for: dial, in: defaults, fallback: .bottom),
            twoHands: flag(PrefKey.twoHands, for: dial, in: defaults, fallback: false),
            ring: SkyRingConfig(
                visibility: value(PrefKey.ringVisibility, for: dial, in: defaults,
                                  fallback: standard.visibility),
                transitionDuration: value(PrefKey.ringTransitionDuration, for: dial, in: defaults, fallback: standard.transitionDuration),
                showsGoldenHour: flag(PrefKey.ringGolden, for: dial, in: defaults,
                                      fallback: standard.showsGoldenHour),
                upTo: value(PrefKey.ringUpTo, for: dial, in: defaults, fallback: standard.upTo)),
            nightStart: value(PrefKey.nightStartsAt, for: dial, in: defaults, fallback: .sunriseSunset))
    }

    /// Réglages du dernier cadran affiché (au lancement).
    static func forSavedDial(defaults: UserDefaults = .standard) -> DialLook {
        let saved = TimeType(rawValue: defaults.string(forKey: PrefKey.dial) ?? "") ?? .trueSolar
        return stored(for: saved, defaults: defaults)
    }

    private static func value<T: RawRepresentable>(_ base: String, for dial: TimeType,
                                                   in defaults: UserDefaults, fallback: T) -> T {
        for candidate in [key(base, for: dial), base] {
            if let raw = defaults.object(forKey: candidate) as? T.RawValue, let value = T(rawValue: raw) {
                return value
            }
        }
        return fallback
    }

    private static func flag(_ base: String, for dial: TimeType,
                             in defaults: UserDefaults, fallback: Bool) -> Bool {
        for candidate in [key(base, for: dial), base] {
            if let value = defaults.object(forKey: candidate) as? Bool { return value }
        }
        return fallback
    }
}
