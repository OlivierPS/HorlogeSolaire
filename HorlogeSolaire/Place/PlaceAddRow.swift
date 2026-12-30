//
//  PlaceAddRow.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import SwiftUI
import SolarCore

/// « Add to places » (version provisoire, avant son intégration à la zone de saisie) : mémorise la saisie
/// sans rien afficher. Grisé, avec sa raison, si le lieu n’est pas valide, n’a pas de nom, est déjà la
/// Home location ou déjà mémorisé, ou si la liste est pleine.
struct PlaceAddRow: View {
    @Binding var memory: PlaceMemory
    let working: PlaceRecord?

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
        VStack(alignment: .leading, spacing: 8) {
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
        }
    }
}

#Preview {
    PlaceAddRow(memory: .constant(PlaceMemory(main: PlaceStore.defaultPlace)), working: nil)
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
