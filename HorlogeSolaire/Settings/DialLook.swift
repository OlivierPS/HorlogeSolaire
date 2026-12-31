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
    var dayNight: DayNightStyle
    /// Durée d’un tour de cadran : 12 h ou 24 h. Celle que le slot montre (voir `shownCycleHours`), non celle qu’il a enregistrée.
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

    /// Clé UserDefaults d’un réglage pour un slot, par exemple « look.cycleHours.slot03 ».
    static func key(_ base: String, for slot: ClockSlot) -> String {
        SlotSettingsKeys.key(base, suffix: slot.id)
    }

    /// Réglages enregistrés pour un slot. À défaut, la valeur par défaut.
    /// `defaults` permet de tester avec des préférences isolées ; par défaut, les vraies.
    static func stored(for slot: ClockSlot, defaults: UserDefaults = .standard) -> DialLook {
        let standard = SkyRingConfig.standard
        return DialLook(
            dayNight: slotValue(PrefKey.dayNight, for: slot, in: defaults, fallback: PrefDefault.dayNight),
            cycleHours: shownCycleHours(for: slot, in: defaults),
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

    /// Le tour de cadran que montre le slot : celui qu’il a enregistré si son design (celui qui s’affiche, voir
    /// `DialDesignCatalog.resolve`) le dessine pour son type d’heure, sinon celui que ce design sait dessiner. La valeur
    /// enregistrée n’est jamais modifiée : revenir à un design qui dessine le tour choisi le rend aussitôt.
    static func shownCycleHours(for slot: ClockSlot, in defaults: UserDefaults) -> CycleHours {
        let stored: CycleHours = slotValue(PrefKey.cycleHours, for: slot, in: defaults, fallback: .twelve)
        return DialDesignCatalog.resolve(designID: slot.designID, timeType: slot.timeType, cycleHours: stored).cycleHours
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
