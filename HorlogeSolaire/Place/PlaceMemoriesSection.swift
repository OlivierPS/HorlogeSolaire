//
//  PlaceMemoriesSection.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI
import SolarCore

/// Les lieux mémorisés (version provisoire, en attendant les boutons d’Explore > Place).
/// « Add to places » mémorise la zone de saisie sans rien afficher ; « Go » recopie un lieu mémorisé dans la
/// saisie et l’affiche sur l’horloge ; « Remove » le retire de la liste.
struct PlaceMemoriesSection: View {
    @Binding var memory: PlaceMemory
    let working: PlaceRecord?
    let onGo: (PlaceRecord) -> Void
    /// Taille qui suit « Larger Text » (iOS, iPadOS) ; fixe sur Mac.
    @ScaledMetric(relativeTo: .subheadline) private var nameSize = 15

    /// Pourquoi la saisie ne peut pas être ajoutée (nil si elle le peut, ou s’il n’y a pas de saisie valide).
    private var refusal: PlaceList.AddRefusal? {
        guard let working else { return nil }
        return memory.refusal(adding: working)
    }

    private var refusalText: LocalizedStringKey? {
        guard let refusal else { return nil }
        switch refusal {
        case .missingName: return "Give the place a name to add it."
        case .isHome: return "This place is already your Home place."
        case .alreadyPresent: return "This place is already in your list."
        case .listFull: return "The list is full."
        case .invalidPlace: return nil
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingsSectionTitle("Places")
            HStack(spacing: 8) {
                Button("Add to places") {
                    if let working { memory.add(working) }
                }
                .disabled(working == nil || refusal != nil)
                Spacer(minLength: 0)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(Palette.gold)
            if let refusalText {
                Text(refusalText)
                    .font(.caption)
                    .foregroundStyle(Palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if memory.places.isEmpty {
                Text("No saved places yet")
                    .font(.system(size: nameSize))
                    .italic()
                    .foregroundStyle(Palette.textFaint)
            } else {
                ForEach(memory.places.sortedPlaces()) { saved in
                    Divider()
                        .overlay(Palette.rule)
                    row(saved)
                }
            }
        }
    }

    private func row(_ saved: SavedPlace) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                Button("Go") {
                    onGo(saved.place)
                }
                Button("Remove", role: .destructive) {
                    memory.remove(id: saved.id)
                }
                Spacer(minLength: 0)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(Palette.gold)
            Text(saved.place.label)
                .font(.system(size: nameSize))
                .foregroundStyle(Palette.ivory)
                .lineLimit(1)
            Text(saved.place.timeZoneIdentifier)
                .font(.caption)
                .foregroundStyle(Palette.textDim)
                .lineLimit(1)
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
