//
//  SkyZonesMigration.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import SolarCore

/// Migration unique des réglages du ciel vers le schéma par cadran de la version 2 : l’ancien anneau
/// (`sky.ringMode`, `sky.showGoldenHour`, valeur du cadran ou globale) et l’ancien `sky.night`
/// (devenu « Up to ») donnent les clés `ring.*.<cadran>` ; le début de la nuit prend « Sunrise and sunset ».
/// La logique de correspondance est pure (`LegacySkySettings`, dans SolarCore). Les anciennes clés
/// restent en place : rien n’est effacé ici.
enum SkyZonesMigration {
    static func run(_ defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: PrefKey.skyZonesMigrationDone) else { return }
        defaults.set(true, forKey: PrefKey.skyZonesMigrationDone)

        let global = LegacySkyValues(
            ringMode: defaults.string(forKey: PrefKey.ringMode),
            showGoldenHour: defaults.object(forKey: PrefKey.showGoldenHour) as? Bool,
            night: defaults.string(forKey: PrefKey.night))

        for dial in TimeType.allCases {
            let own = LegacySkyValues(
                ringMode: defaults.string(forKey: DialLook.key(PrefKey.ringMode, for: dial)),
                showGoldenHour: defaults.object(
                    forKey: DialLook.key(PrefKey.showGoldenHour, for: dial)) as? Bool)
            // Rien d’enregistré avant : les valeurs par défaut de la version 2 suffisent.
            guard own != LegacySkyValues() || global != LegacySkyValues() else { continue }
            let migrated = LegacySkySettings.migrate(dial: own, global: global)
            defaults.set(migrated.ring.visibility.rawValue, forKey: DialLook.key(PrefKey.ringVisibility, for: dial))
            defaults.set(migrated.ring.transitionDuration.rawValue, forKey: DialLook.key(PrefKey.ringTransitionDuration, for: dial))
            defaults.set(migrated.ring.showsGoldenHour, forKey: DialLook.key(PrefKey.ringGolden, for: dial))
            defaults.set(migrated.ring.upTo.rawValue, forKey: DialLook.key(PrefKey.ringUpTo, for: dial))
            defaults.set(migrated.nightStart.rawValue, forKey: DialLook.key(PrefKey.nightStartsAt, for: dial))
        }
    }
}
