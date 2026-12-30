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
    /// Le lieu du slot affiché (le sien, sinon Home) : le lieu normal de l’horloge, hors exploration.
    let slotPlace: PlaceRecord

    /// La saisie vit ici, et non dans la feuille : elle survit à sa fermeture.
    @State private var draft = PlaceDraft()
    @State private var showsOtherPlace = false

    private var isExploring: Bool { exploration != nil }

    /// Lieu actuellement affiché : le lieu exploré, sinon le lieu du slot.
    private var shown: PlaceRecord { exploration ?? slotPlace }

    /// Affiche ce lieu sur l’horloge, en exploration. Home est un lieu comme un autre : s’y rendre pendant une
    /// exploration la continue (lignes dorées, lieu en or, pas de saut de mise en page) ; on n’en sort que par le
    /// bouton de retour sous l’horloge. Hors exploration, se rendre au lieu du slot, où l’on est déjà, ne fait rien.
    private func go(to place: PlaceRecord) {
        if exploration == nil && place.isSamePlace(as: slotPlace) { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            exploration = place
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
                VStack(alignment: .leading, spacing: 8) {
                    Group {
                        if shown.isSamePlace(as: slotPlace) {
                            Text("Exploration: the clock shows this slot’s place.")
                        } else {
                            Text("Exploration: the clock shows a different place.")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(Palette.gold)
                    .fixedSize(horizontal: false, vertical: true)
                    // Le lieu affiché n’est ni Home ni mémorisé (et il a un nom) : on peut le garder.
                    if memory.refusal(adding: shown) == nil {
                        Button {
                            memory.add(shown)
                        } label: {
                            Label("Add to places", systemImage: "plus")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .tint(Palette.gold)
                    }
                }
            }
            if memory.main == PlaceStore.defaultPlace {
                Text("Home location is Greenwich until you set your own, in the Settings tab.")
                    .font(.caption)
                    .foregroundStyle(Palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            PlaceShortcuts(memory: $memory, shown: shown, slotPlace: slotPlace, onGo: show(_:))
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
        .onAppear { draft.fill(exploration ?? slotPlace) }
        .sheet(isPresented: $showsOtherPlace) {
            OtherPlaceSheet(draft: $draft, memory: $memory, shown: shown, onGo: goFromSheet(_:))
        }
    }
}

#Preview {
    PlaceSettings(memory: .constant(PlaceMemory(main: PlaceStore.defaultPlace)),
                  exploration: .constant(nil),
                  slotPlace: PlaceStore.defaultPlace)
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
