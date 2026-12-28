//
//  HomeLocationSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Le contenu de la section « Home location » de l’onglet Settings : la zone de saisie des lieux, avec
/// « Save » comme action. Elle enregistre le lieu de référence (`PlaceRegister.main`), sans exploration.
/// Même composant que dans Explore > Place (`PlaceEntryZone`).
struct HomeLocationSettings: View {
    @Binding var memory: PlaceMemory

    @State private var draft = PlaceDraft()

    private var isDefault: Bool { memory.main == PlaceStore.defaultPlace }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isDefault {
                Text("Home location is Greenwich until you set your own. Fill in the fields below, or use My location, then Save it in Home location.")
                    .font(.caption)
                    .foregroundStyle(Palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            PlaceEntryZone(draft: $draft, shown: memory.main,
                           onGo: { memory.save($0, in: .main) }, action: .save)
        }
        .onAppear { draft.fill(memory.main) }
        .onChange(of: memory.main) { _, place in draft.fill(place) }
    }
}

#Preview {
    HomeLocationSettings(memory: .constant(PlaceMemory(main: PlaceStore.defaultPlace)))
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
