//
//  AppSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// Onglet Settings : les réglages qui valent pour toute l’app, quel que soit le slot affiché.
struct AppSettings: View {
    @AppStorage(PrefKey.blackBackground) private var blackBackground = false
    @AppStorage(DisplayKey.keepAwake) private var keepAwake = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Black background", isOn: $blackBackground)
            Toggle("Keep screen on", isOn: $keepAwake)
            #if os(iOS)
            AboutRow()
            #endif
        }
        .toggleStyle(.trailingSwitch)
        .tint(Palette.gold)
    }
}
