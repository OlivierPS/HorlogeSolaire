//
//  LegacyDialMigration.swift
//  HorlogeSolaire
//

import Foundation
import SolarCore

/// Migration unique : les quatre anciens cadrans latins deviennent le cadran « latin ».
/// Reprend le cadran affiché, la position du zéro et l’état « désactivé ». N’efface rien d’autre.
enum LegacyDialMigration {
    private static let doneKey = "migration.latinDialsMerged"

    static func run(_ defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: doneKey) else { return }
        defaults.set(true, forKey: doneKey)

        let displayed = defaults.string(forKey: PrefKey.dial)
        let disabledRaw = defaults.string(forKey: EnabledDials.key) ?? ""
        let disabled = Set(disabledRaw.split(separator: ",").map(String.init))
        let legacy = Set(LegacyDial.latinRawValues)

        let displayedWasLatin = displayed.map { legacy.contains($0) } ?? false
        if displayedWasLatin {
            defaults.set(DialKind.latin.rawValue, forKey: PrefKey.dial)
        }
        if displayedWasLatin || !disabled.isDisjoint(with: legacy) {
            let zero = LegacyDial.latinZeroPosition(displayed: displayed, disabled: disabled)
            defaults.set(zero.rawValue, forKey: DialLook.key(PrefKey.zeroPosition, for: .latin))
        }
        if LegacyDial.latinIsDisabled(disabled) {
            defaults.set(disabledRaw + "," + DialKind.latin.rawValue, forKey: EnabledDials.key)
        }
    }
}
