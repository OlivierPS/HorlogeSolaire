//
//  SlotSettingsKeys.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import SolarCore

/// Une valeur enregistrée dans `UserDefaults` pour un réglage d’un slot.
enum SlotSettingValue: Equatable, Sendable {
    case string(String)
    case int(Int)
    case bool(Bool)
}

/// Les réglages enregistrés d’un slot : la valeur brute de chaque base de clé qui a une valeur.
/// Une base absente signifie « valeur par défaut » (celle du type d’heure du slot).
/// Un instantané se copie, se compare et s’applique à un autre slot : c’est le même mécanisme
/// pour la duplication, la suppression et les préréglages.
struct SlotSettingsSnapshot: Equatable, Sendable {
    var values: [String: SlotSettingValue] = [:]
}

/// L’inventaire de tous les réglages d’un slot. Une clé se forme ainsi : `<base>.<suffixe>`,
/// où le suffixe est l’identifiant du slot.
///
/// Cette liste est la seule à connaître les bases de clés par slot : la copie, l’effacement et les
/// presets n’oublient rien tant qu’elle est à jour. Quand un champ s’ajoute à `DialLook` ou à
/// `DialDisplay`, il faut l’y ajouter ; le test `lookHasExactlyTheFieldsTheInventoryKnows` échoue sinon.
enum SlotSettingsKeys {

    enum Kind: Sendable {
        case string, int, bool
    }

    struct Entry: Sendable {
        let base: String
        let kind: Kind
    }

    /// Toutes les bases de clés par slot, avec le type de la valeur enregistrée.
    static let entries: [Entry] = [
        Entry(base: PrefKey.handStyle, kind: .string),
        Entry(base: PrefKey.dialBackground, kind: .string),
        Entry(base: PrefKey.dayNight, kind: .string),
        Entry(base: PrefKey.cycleHours, kind: .int),
        Entry(base: PrefKey.zeroPosition, kind: .string),
        Entry(base: PrefKey.twoHands, kind: .bool),
        Entry(base: PrefKey.ringVisibility, kind: .string),
        Entry(base: PrefKey.ringTransitionDuration, kind: .int),
        Entry(base: PrefKey.ringGolden, kind: .bool),
        Entry(base: PrefKey.ringUpTo, kind: .string),
        Entry(base: PrefKey.nightStartsAt, kind: .string),
        Entry(base: DialDisplay.keyBase, kind: .int)
    ]

    /// Les bases seules, dans l’ordre de l’inventaire.
    static var bases: [String] { entries.map { $0.base } }

    /// La clé d’un réglage pour un suffixe : « ring.mode.slot03 ».
    static func key(_ base: String, suffix: String) -> String {
        "\(base).\(suffix)"
    }

    // MARK: - Slots

    /// Les réglages enregistrés sous les clés d’un suffixe. Une valeur d’un autre type que prévu est ignorée.
    static func snapshot(suffix: String, defaults: UserDefaults = .standard) -> SlotSettingsSnapshot {
        var snapshot = SlotSettingsSnapshot()
        for entry in entries {
            if let value = read(entry, suffix: suffix, defaults: defaults) {
                snapshot.values[entry.base] = value
            }
        }
        return snapshot
    }

    /// Remplace les réglages d’un suffixe par ceux de l’instantané : les valeurs présentes sont écrites,
    /// les clés dont la base est absente de l’instantané sont effacées (elles reprennent leur défaut).
    static func apply(_ snapshot: SlotSettingsSnapshot, suffix: String, defaults: UserDefaults = .standard) {
        for entry in entries {
            let storageKey = key(entry.base, suffix: suffix)
            if let value = snapshot.values[entry.base] {
                write(value, forKey: storageKey, defaults: defaults)
            } else {
                defaults.removeObject(forKey: storageKey)
            }
        }
    }

    /// Copie les réglages d’un suffixe vers un autre (duplication d’un slot). La source reste intacte.
    static func copy(from source: String, to destination: String, defaults: UserDefaults = .standard) {
        apply(snapshot(suffix: source, defaults: defaults), suffix: destination, defaults: defaults)
    }

    /// Efface tous les réglages d’un suffixe (suppression d’un slot).
    static func remove(suffix: String, defaults: UserDefaults = .standard) {
        apply(SlotSettingsSnapshot(), suffix: suffix, defaults: defaults)
    }

    // MARK: - Lecture et écriture

    private static func read(_ entry: Entry, suffix: String, defaults: UserDefaults) -> SlotSettingValue? {
        guard let object = defaults.object(forKey: key(entry.base, suffix: suffix)) else { return nil }
        switch entry.kind {
        case .string:
            guard let value = object as? String else { return nil }
            return SlotSettingValue.string(value)
        case .int:
            guard let value = object as? Int else { return nil }
            return SlotSettingValue.int(value)
        case .bool:
            guard let value = object as? Bool else { return nil }
            return SlotSettingValue.bool(value)
        }
    }

    private static func write(_ value: SlotSettingValue, forKey storageKey: String, defaults: UserDefaults) {
        switch value {
        case .string(let text): defaults.set(text, forKey: storageKey)
        case .int(let number): defaults.set(number, forKey: storageKey)
        case .bool(let flag): defaults.set(flag, forKey: storageKey)
        }
    }
}
