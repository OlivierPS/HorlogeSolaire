//
//  SlotsMigration.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import SolarCore

/// Migration unique vers les slots : `dials.disabled` (l’état actif de chaque type d’heure) et
/// `clock.dial` (le dernier type d’heure affiché) donnent la liste des slots et le slot affiché ;
/// les anciens réglages de chaque type d’heure sont copiés sous les clés de son slot.
/// La logique de correspondance est pure, dans SolarCore (`LegacySlotMigration`). Les anciennes
/// clés restent en place : rien n’est effacé ici (réversibilité).
///
/// À lancer après `LegacyDialMigration.run()` et `SkyZonesMigration.run()`, qui mettent d’abord
/// les anciens réglages au schéma par type d’heure. Le drapeau est posé à la fin, y compris
/// quand une liste de slots existe déjà (elle l’emporte, rien n’est copié).
enum SlotsMigration {
    static let doneKey = "migration.clockSlots"
    /// Anciennes clés lues par la migration (celles de la version 1).
    static let legacyDisabledKey = LegacyDialMigration.disabledKey
    static let legacyDialKey = LegacyDialMigration.displayedKey

    static func run(_ defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: doneKey) else { return }
        defer { defaults.set(true, forKey: doneKey) }

        guard ClockSlotStorage.loadList(defaults) == nil else { return }

        let result = LegacySlotMigration.migrate(
            disabledRaw: defaults.string(forKey: legacyDisabledKey),
            savedDialRaw: defaults.string(forKey: legacyDialKey))
        for type in TimeType.allCases {
            guard let id = result.slotID(for: type) else { continue }
            let snapshot = SlotSettingsKeys.legacySnapshot(for: type, defaults: defaults)
            SlotSettingsKeys.apply(snapshot, suffix: id, defaults: defaults)
        }
        ClockSlotStorage.save(result.list, currentID: result.currentID, in: defaults)
    }
}
