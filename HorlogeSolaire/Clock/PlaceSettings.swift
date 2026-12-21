//
//  PlaceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Panneau Place : zone de saisie, sources pour le remplir, cinq mémoires.
/// Rien n’agit sur l’horloge tant qu’on n’appuie pas sur « Go » : la saisie ne l’affiche pas en direct.
/// Main location est le lieu de référence : s’y rendre met fin à l’exploration.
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

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isExploring {
                Text("Exploration: the clock shows this place at the same local time as your Main location. Main location is unchanged.")
                    .font(.caption)
                    .foregroundStyle(Palette.gold)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if memory.main == PlaceStore.defaultPlace {
                Text("Main location is Greenwich until you set your own. Fill in the fields below, or use My location, then Save it in Main location.")
                    .font(.caption)
                    .foregroundStyle(Palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            WorkingPlaceFields(draft: $draft)
            PlaceFillSection(draft: $draft, onGo: go(to:))
            goButton
            PlaceMemoriesSection(memory: $memory, working: working,
                                 onGo: { place in
                                     draft.fill(place)
                                     go(to: place)
                                 })
        }
        .onAppear { draft.fill(exploration ?? memory.main) }
    }

    /// Reporte la saisie sur l’horloge. Grisé si la saisie est invalide ou déjà affichée.
    private var goButton: some View {
        Button {
            if let working { go(to: working) }
        } label: {
            Label("Go", systemImage: "binoculars")
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .tint(Palette.gold)
        .disabled(working == nil || working == shown)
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
