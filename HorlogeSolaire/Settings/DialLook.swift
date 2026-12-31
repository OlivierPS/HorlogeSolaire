//
//  DialLook.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import Foundation
import SolarCore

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
    /// Anneau du ciel : mode, durée de la transition, heure dorée, crépuscule le plus sombre
    /// (clés `ring.*.<suffixe>`).
    var ring: SkyRingConfig = .standard
    /// Début de la nuit pour l’indicateur jour/nuit (clé `night.startsAt.<suffixe>`).
    /// Ignoré pour le latin : voir `DialPhase.resolve`.
    var nightStart: NightStart = .sunriseSunset

    /// Options de mise en page transmises au calcul (voir `PlaceRecord.input`).
    func layout(for timeType: TimeType) -> DialLayout {
        DialLayout(cycleHours: cycleHours,
                   zeroPosition: timeType.allowsZeroPositionChoice(cycleHours: cycleHours) ? zeroPosition : nil,
                   minuteHand: timeType.allowsTwoHandsChoice(cycleHours: cycleHours) && twoHands)
    }

    /// Même chose pour un slot : la mise en page dépend de son type d’heure.
    func layout(for slot: ClockSlot) -> DialLayout {
        layout(for: slot.timeType)
    }

    // MARK: - Slots

    /// Clé UserDefaults d’un réglage pour un slot, par exemple « clock.handStyle.slot03 ».
    static func key(_ base: String, for slot: ClockSlot) -> String {
        SlotSettingsKeys.key(base, suffix: slot.id)
    }

    /// Réglages enregistrés pour un slot. À défaut, la valeur par défaut.
    /// `defaults` permet de tester avec des préférences isolées ; par défaut, les vraies.
    static func stored(for slot: ClockSlot, defaults: UserDefaults = .standard) -> DialLook {
        let standard = SkyRingConfig.standard
        return DialLook(
            handStyle: slotValue(PrefKey.handStyle, for: slot, in: defaults, fallback: .dauphine),
            dialBackground: slotValue(PrefKey.dialBackground, for: slot, in: defaults,
                                      fallback: PrefDefault.dialBackground),
            dayNight: slotValue(PrefKey.dayNight, for: slot, in: defaults, fallback: PrefDefault.dayNight),
            cycleHours: slotValue(PrefKey.cycleHours, for: slot, in: defaults, fallback: .twelve),
            zeroPosition: slotValue(PrefKey.zeroPosition, for: slot, in: defaults, fallback: .bottom),
            twoHands: slotFlag(PrefKey.twoHands, for: slot, in: defaults, fallback: false),
            ring: SkyRingConfig(
                visibility: slotValue(PrefKey.ringVisibility, for: slot, in: defaults,
                                      fallback: standard.visibility),
                transitionDuration: slotValue(PrefKey.ringTransitionDuration, for: slot, in: defaults,
                                              fallback: standard.transitionDuration),
                showsGoldenHour: slotFlag(PrefKey.ringGolden, for: slot, in: defaults,
                                          fallback: standard.showsGoldenHour),
                upTo: slotValue(PrefKey.ringUpTo, for: slot, in: defaults, fallback: standard.upTo)),
            nightStart: slotValue(PrefKey.nightStartsAt, for: slot, in: defaults, fallback: .sunriseSunset))
    }

    private static func slotValue<T: RawRepresentable>(_ base: String, for slot: ClockSlot,
                                                       in defaults: UserDefaults, fallback: T) -> T {
        if let raw = defaults.object(forKey: key(base, for: slot)) as? T.RawValue, let value = T(rawValue: raw) {
            return value
        }
        return fallback
    }

    private static func slotFlag(_ base: String, for slot: ClockSlot,
                                 in defaults: UserDefaults, fallback: Bool) -> Bool {
        (defaults.object(forKey: key(base, for: slot)) as? Bool) ?? fallback
    }
}
