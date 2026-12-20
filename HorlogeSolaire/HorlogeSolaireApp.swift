//
//  HorlogeSolaireApp.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 13.12.2026.
//

import SwiftUI

@main
struct HorlogeSolaireApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            ClockCommands()
        }
    }
}
