//
//  PlaceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Panneau Place : la zone de saisie (avec ses sources et « Go »), « Add to places », puis les destinations
/// (Home, puis les lieux mémorisés, en boutons).
/// Rien n’agit sur l’horloge tant qu’on n’appuie pas sur « Go » ou sur un bouton de destination : la saisie
/// ne l’affiche pas en direct. Home location est le lieu de référence : s’y rendre met fin à l’exploration.
struct PlaceSettings: View {
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?

    @State private var draft = PlaceDraft()

    private var isExploring: Bool { exploration != nil }

    private var working: PlaceRecord? { draft.record }

    /// Lieu actuellement affiché : le lieu exploré, sinon le lieu de référence.
    private var shown: PlaceRecord { exploration ?? memory.main }

    /// Affiche ce lieu sur l’horloge. Le lieu de référence ne s’explore pas : on y revient.
    private func go(to place: PlaceRecord) {
        withAnimation(.easeInOut(duration: 0.3)) {
            exploration = place == memory.main ? nil : place
        }
    }

    /// Un bouton de destination : affiche le lieu, et la zone de saisie le reprend.
    private func show(_ place: PlaceRecord) {
        draft.fill(place)
        go(to: place)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isExploring {
                Text("Exploration: the clock shows this place in real time. Home location is unchanged.")
                    .font(.caption)
                    .foregroundStyle(Palette.gold)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if memory.main == PlaceStore.defaultPlace {
                Text("Home location is Greenwich until you set your own, in the Settings tab.")
                    .font(.caption)
                    .foregroundStyle(Palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            PlaceEntryZone(draft: $draft, shown: shown, onGo: go(to:), fillHome: memory.main)
            PlaceAddRow(memory: $memory, working: working)
            PlaceShortcuts(memory: $memory, shown: shown, onGo: show(_:))
        }
        .onAppear { draft.fill(exploration ?? memory.main) }
    }
}

#Preview {
    PlaceSettings(memory: .constant(PlaceMemory(main: PlaceStore.defaultPlace)),
                  exploration: .constant(nil))
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
