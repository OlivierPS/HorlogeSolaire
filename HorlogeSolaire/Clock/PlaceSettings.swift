//
//  PlaceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Panneau Place : lieu de travail, sources pour le remplir, cinq mémoires.
/// Le lieu de travail n'agit sur l'horloge que lorsque « Show on clock » est activé (exploration).
struct PlaceSettings: View {
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?

    @State private var draft = PlaceDraft()

    private var isExploring: Bool { exploration != nil }

    private var working: PlaceRecord? { draft.record }

    private var showOnClock: Binding<Bool> {
        Binding(
            get: { exploration != nil },
            set: { isOn in
                withAnimation(.easeInOut(duration: 0.3)) {
                    exploration = isOn ? (working ?? memory.main) : nil
                }
            })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: showOnClock) {
                Label("Show on clock", systemImage: "binoculars")
            }
            .toggleStyle(.switch)
            .tint(Palette.gold)
            .disabled(working == nil && !isExploring)
            if isExploring {
                Text("Exploration: the clock shows this place at 12:00 legal time. Your Main location is unchanged.")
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
            PlaceFillSection(draft: $draft)
            PlaceMemoriesSection(memory: $memory, working: working, onLoad: { draft.fill($0) })
        }
        .onAppear { draft.fill(exploration ?? memory.main) }
        .onChange(of: working) { _, newValue in
            if isExploring, let newValue { exploration = newValue }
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
