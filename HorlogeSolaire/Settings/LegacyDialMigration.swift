//
//  LegacyDialMigration.swift
//  HorlogeSolaire
//

import Foundation
import SolarCore

/// Migration unique : les quatre anciens cadrans latins deviennent le cadran « latin ».
/// Reprend le cadran affiché, la position du zéro et l’état « désactivé ». N’efface rien d’autre.
/// Elle précède `SlotsMigration`, qui lit les mêmes anciennes clés pour former la liste des slots.
enum LegacyDialMigration {
    private static let doneKey = "migration.latinDialsMerged"
    /// Anciennes clés de la version 1 : le dernier cadran affiché, et les cadrans désactivés
    /// (liste séparée par des virgules). Plus aucune partie de l’app ne les écrit après la migration.
    static let displayedKey = "clock.dial"
    static let disabledKey = "dials.disabled"

    static func run(_ defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: doneKey) else { return }
        defaults.set(true, forKey: doneKey)

        let displayed = defaults.string(forKey: displayedKey)
        let disabledRaw = defaults.string(forKey: disabledKey) ?? ""
        let disabled = Set(disabledRaw.split(separator: ",").map(String.init))
        let legacy = Set(LegacyDial.latinRawValues)

        let displayedWasLatin = displayed.map { legacy.contains($0) } ?? false
        if displayedWasLatin {
            defaults.set(TimeType.latin.rawValue, forKey: displayedKey)
        }
        if displayedWasLatin || !disabled.isDisjoint(with: legacy) {
            let zero = LegacyDial.latinZeroPosition(displayed: displayed, disabled: disabled)
            defaults.set(zero.rawValue, forKey: DialLook.key(PrefKey.zeroPosition, for: .latin))
        }
        if LegacyDial.latinIsDisabled(disabled) {
            defaults.set(disabledRaw + "," + TimeType.latin.rawValue, forKey: disabledKey)
        }
    }
}
