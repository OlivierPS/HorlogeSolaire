//
//  AppSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Onglet Settings : les réglages qui valent pour toute l’app, quel que soit le slot affiché.
/// Le lieu de référence (Home location) est une section ouvrable ; fermée, elle rappelle son nom.
struct AppSettings: View {
    @Binding var memory: PlaceMemory

    @SceneStorage("panel.settings.home") private var homeOpen = false
    @AppStorage(PrefKey.blackBackground) private var blackBackground = false
    @AppStorage(DisplayKey.keepAwake) private var keepAwake = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DisclosureGroup(isExpanded: $homeOpen) {
                HomeLocationSettings(memory: $memory)
            } label: {
                PanelSectionLabel("Home location") {
                    if !homeOpen {
                        Text(memory.main.label)
                    }
                }
            }
            Divider()
                .overlay(Palette.rule)
            Toggle("Black background", isOn: $blackBackground)
            Toggle("Keep screen on", isOn: $keepAwake)
            #if os(iOS)
            AboutRow()
            #endif
        }
        .disclosureGroupStyle(PanelDisclosureStyle())
        .toggleStyle(.trailingSwitch)
        .tint(Palette.gold)
    }
}

#Preview {
    AppSettings(memory: .constant(PlaceMemory(main: PlaceStore.defaultPlace)))
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
