//
//  PlaceMemoriesSection.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI
import SolarCore

/// Les cinq mémoires de lieux : Go recopie la mémoire dans la saisie et l’affiche sur l’horloge,
/// Save y enregistre la zone de saisie.
struct PlaceMemoriesSection: View {
    @Binding var memory: PlaceMemory
    let working: PlaceRecord?
    let onGo: (PlaceRecord) -> Void
    /// Tailles qui suivent « Larger Text » (iOS, iPadOS) ; fixes sur Mac.

    @ScaledMetric(relativeTo: .subheadline) private var nameSize = 15
    /// Largeur de la colonne des titres de mémoire : elle grandit avec le texte.
    @ScaledMetric(relativeTo: .footnote) private var slotTitleWidth = 100

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingsSectionTitle("Memories")
            ForEach(Array(PlaceRegister.allCases.enumerated()), id: \.offset) { index, slot in
                if index > 0 {
                    Divider()
                        .overlay(Palette.rule)
                }
                slotRow(slot)
            }
        }
    }

    private func slotRow(_ slot: PlaceRegister) -> some View {
        let stored = memory[slot]
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                Text(slot.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.ivory)
                    .frame(width: slotTitleWidth, alignment: .leading)
                Button("Save") {
                    if let working { memory.save(working, in: slot) }
                }
                .disabled(working == nil || working == stored)
                Button("Go") {
                    if let stored { onGo(stored) }
                }
                .disabled(stored == nil)
                Spacer(minLength: 0)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(Palette.gold)
            if let stored {
                Text(stored.label)
                    .font(.system(size: nameSize))
                    .foregroundStyle(Palette.ivory)
                    .lineLimit(1)
                Text(stored.timeZoneIdentifier)
                    .font(.caption)
                    .foregroundStyle(Palette.textDim)
                    .lineLimit(1)
            } else {
                Text("Empty")
                    .font(.system(size: nameSize))
                    .italic()
                    .foregroundStyle(Palette.textFaint)
            }
        }
    }
}

#Preview {
    PlaceMemoriesSection(memory: .constant(PlaceMemory(main: PlaceStore.defaultPlace)),
                         working: nil, onGo: { _ in })
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
