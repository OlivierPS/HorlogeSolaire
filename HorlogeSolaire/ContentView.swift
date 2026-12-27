//
//  ContentView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 13.12.2026.
//

import SwiftUI

struct ContentView: View {
    @Environment(ClockSlotStore.self) private var store

    var body: some View {
        // Chaque fenêtre démarre sur le dernier slot affiché ; ensuite, elle garde le sien.
        ClockScreen(initialSlot: store.currentSlot)
            .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .environment(ClockSlotStore(defaults: UserDefaults(suiteName: "preview.ContentView")!))
}
