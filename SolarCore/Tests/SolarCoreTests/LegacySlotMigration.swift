//
//  LegacySlotMigration.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 27.12.2026.
//

/// Résultat de la migration : la liste des slots et le slot à afficher au lancement.
public struct MigratedSlots: Sendable, Equatable {
    public let list: ClockSlotList
    public let currentID: String

    /// L’identifiant du slot créé pour un ancien type d’heure (les anciens réglages de ce type
    /// d’heure doivent être copiés sous les clés de ce slot). Toujours présent après la migration.
    public func slotID(for timeType: TimeType) -> String? {
        list.slots.first { $0.timeType == timeType }?.id
    }
}

/// Migration pure des réglages d’avant les slots : `dials.disabled` (les types d’heure désactivés)
/// et `clock.dial` (le dernier type d’heure affiché) donnent un slot par type d’heure.
/// Rien n’est lu ni écrit ici : l’app passe les valeurs brutes, enregistre le résultat et copie
/// les anciens réglages de chaque type d’heure vers les clés de son slot (voir `slotID(for:)`).
/// Les anciennes clés ne sont pas supprimées (réversibilité).
///
/// Les règles reprennent celles de la version 1, pour que l’utilisateur retrouve la même horloge :
/// - un type d’heure inconnu dans `dials.disabled` est ignoré ;
/// - si la liste désactivait tous les types d’heure, elle est lue comme « aucun désactivé »
///   (`EnabledDials.parse`) ;
/// - un `clock.dial` absent ou inconnu vaut `trueSolar` ;
/// - si le type d’heure affiché est désactivé, c’est le suivant actif qui s’affiche
///   (ce que faisait `ClockScreen.reloadOptions()` au lancement).
public enum LegacySlotMigration {
    public static func migrate(disabledRaw: String?, savedDialRaw: String?) -> MigratedSlots {
        let disabled = parseDisabled(disabledRaw)
        let initial = ClockSlotList.initial()
        var slots = initial.slots
        for index in slots.indices {
            slots[index].isActive = !disabled.contains(slots[index].timeType)
        }
        // `parseDisabled` laisse toujours au moins un type d’heure actif : la liste est valide.
        let list = ClockSlotList(slots: slots, nextSerial: initial.nextSerial) ?? initial

        let saved = savedDialRaw.flatMap { TimeType(rawValue: $0) } ?? .trueSolar
        let savedSlot = list.slots.first { $0.timeType == saved }
        let current: ClockSlot
        if let savedSlot, savedSlot.isActive {
            current = savedSlot
        } else if let savedSlot {
            current = list.next(after: savedSlot.id)
        } else {
            current = list.firstActive
        }
        return MigratedSlots(list: list, currentID: current.id)
    }

    /// Les types d’heure désactivés d’après la valeur brute de `dials.disabled`
    /// (liste séparée par des virgules). Même règle que `EnabledDials.parse`.
    static func parseDisabled(_ raw: String?) -> Set<TimeType> {
        guard let raw else { return [] }
        let set = Set(raw.split(separator: ",").compactMap { TimeType(rawValue: String($0)) })
        return set.count < TimeType.allCases.count ? set : []
    }
}
