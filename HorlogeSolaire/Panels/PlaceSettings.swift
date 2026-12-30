//
//  PlaceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Panneau Place : les destinations (Home, puis les lieux mémorisés, en boutons) et « Other place… », qui ouvre
/// la feuille de saisie (`OtherPlaceSheet`).
/// Rien n’agit sur l’horloge tant qu’on n’appuie pas sur un bouton de destination ou sur « Go » : la saisie ne
/// l’affiche pas en direct. Home location est le lieu de référence : s’y rendre met fin à l’exploration.
struct PlaceSettings: View {
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?

    /// La saisie vit ici, et non dans la feuille : elle survit à sa fermeture.
    @State private var draft = PlaceDraft()
    @State private var showsOtherPlace = false

    private var isExploring: Bool { exploration != nil }

    /// Lieu actuellement affiché : le lieu exploré, sinon le lieu de référence.
    private var shown: PlaceRecord { exploration ?? memory.main }

    /// Affiche ce lieu sur l’horloge. Le lieu de référence ne s’explore pas : on y revient.
    private func go(to place: PlaceRecord) {
        withAnimation(.easeInOut(duration: 0.3)) {
            exploration = place == memory.main ? nil : place
        }
    }

    /// Un bouton de destination : affiche le lieu, et la saisie le reprend.
    private func show(_ place: PlaceRecord) {
        draft.fill(place)
        go(to: place)
    }

    /// « Go » de la feuille : affiche le lieu et ferme la feuille.
    private func goFromSheet(_ place: PlaceRecord) {
        showsOtherPlace = false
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
            PlaceShortcuts(memory: $memory, shown: shown, onGo: show(_:))
            Button {
                showsOtherPlace = true
            } label: {
                Label("Other place…", systemImage: "mappin.and.ellipse")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(Palette.gold)
        }
        .onAppear { draft.fill(exploration ?? memory.main) }
        .sheet(isPresented: $showsOtherPlace) {
            OtherPlaceSheet(draft: $draft, memory: $memory, shown: shown, onGo: goFromSheet(_:))
        }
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
