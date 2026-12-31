//
//  HorlogeSolaireApp.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 13.12.2026.
//

import SwiftUI

@main
struct HorlogeSolaireApp: App {
    /// La liste des slots, partagée par toutes les fenêtres. Créée une seule fois.
    @State private var slotStore: ClockSlotStore

    init() {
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
