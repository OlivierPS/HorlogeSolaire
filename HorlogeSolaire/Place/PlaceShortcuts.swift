//
//  PlaceShortcuts.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import SwiftUI
import SolarCore

/// Les destinations d’Explore > Place : Home (toujours là, en tête), puis les lieux mémorisés par ordre
/// alphabétique. Un bouton affiche le lieu sur l’horloge ; celui du lieu affiché est marqué (contour doré,
/// graisse, trait « sélectionné » pour VoiceOver). Un menu contextuel retire un lieu mémorisé.
struct PlaceShortcuts: View {
    @Binding var memory: PlaceMemory
    /// Le lieu affiché sur l’horloge (exploré, sinon Home).
    let shown: PlaceRecord
    let onGo: (PlaceRecord) -> Void

    /// Largeur minimale d’un bouton : elle grandit avec « Larger Text » (iOS, iPadOS), fixe sur Mac.
    @ScaledMetric(relativeTo: .subheadline) private var cellWidth = 120

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            EqualColumnsLayout(minimumWidth: cellWidth, spacing: 8) {
                destination(memory.main) {
                    Label("Home", systemImage: "house")
                }
                .accessibilityValue(memory.main.label)
                .help(memory.main.label)
                ForEach(memory.places.sortedPlaces()) { saved in
                    destination(saved.place) {
                        Text(verbatim: saved.name)
                    }
                    .help(saved.place.label)
                    .contextMenu {
                        Button("Remove", role: .destructive) {
                            memory.remove(id: saved.id)
                        }
                    }
                }
            }
            if memory.places.isEmpty {
                Text("Saved places appear here. Use Add to places, above.")
                    .font(.caption)
                    .foregroundStyle(Palette.textFaint)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Un bouton de destination. Le lieu affiché est marqué ; la comparaison ignore le nom (`isSamePlace`).
    private func destination<Content: View>(_ place: PlaceRecord,
                                            @ViewBuilder label: () -> Content) -> some View {
        let isShown = place.isSamePlace(as: shown)
        return Button {
            onGo(place)
        } label: {
            label()
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 8))
        .controlSize(.small)
        .tint(Palette.gold)
        .fontWeight(isShown ? .semibold : .regular)
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Palette.gold, lineWidth: 1.5)
                .opacity(isShown ? 1 : 0)
                .allowsHitTesting(false)
        }
        .accessibilityAddTraits(isShown ? .isSelected : [])
    }
}

#Preview {
    let memory: PlaceMemory = {
        var memory = PlaceMemory(main: PlaceStore.defaultPlace)
        memory.add(PlaceRecord(name: "Sydney", latitudeDeg: -33.8688, longitudeDeg: 151.2093,
                               timeZoneIdentifier: "Australia/Sydney"))
        memory.add(PlaceRecord(name: "Bern", latitudeDeg: 46.948, longitudeDeg: 7.4474,
                               timeZoneIdentifier: "Europe/Zurich"))
        return memory
    }()
    PlaceShortcuts(memory: .constant(memory), shown: PlaceStore.defaultPlace, onGo: { _ in })
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
