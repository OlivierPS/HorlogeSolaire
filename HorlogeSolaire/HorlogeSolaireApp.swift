//
//  HorlogeSolaireApp.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 13.12.2026.
//

import SwiftUI

@main
struct HorlogeSolaireApp: App {
    /// La liste des slots, partagée par toutes les fenêtres. Créée une seule fois, après les migrations.
    @State private var slotStore: ClockSlotStore

    init() {
        // Ordre imposé : chaque migration part des réglages que la précédente a mis au bon schéma.
        LegacyDialMigration.run()
        SkyZonesMigration.run()
        SlotsMigration.run()
        _slotStore = State(initialValue: ClockSlotStore())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(slotStore)
        }
        .commands {
            ClockCommands()
        }
    }
}
