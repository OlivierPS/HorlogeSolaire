//
//  SlotsSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Onglet Slots : le nombre de slots actifs, et le bouton qui ouvre la gestion des slots dans une sheet.
/// Cette vue n’observe pas le magasin : elle présente la sheet, et ne doit pas être recalculée à chaque
/// changement de la liste pendant que la sheet est ouverte (le compteur est dans `ActiveSlotsCount`).
struct SlotsSettings: View {
    /// L’identifiant du slot affiché dans cette fenêtre.
    let displayedID: String
    /// Le nom du lieu de référence (Main location), rappelé dans l’éditeur de nom d’un slot.
    let placeName: String

    @State private var showsSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ActiveSlotsCount()
            Button("Manage slots…") { showsSheet = true }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(Palette.gold)
        }
        .sheet(isPresented: $showsSheet) {
            SlotsSheet(displayedID: displayedID, placeName: placeName)
        }
    }
}

/// « Active slots 3 / 4 » : la seule partie de l’onglet qui suit la liste.
private struct ActiveSlotsCount: View {
    @Environment(ClockSlotStore.self) private var store

    var body: some View {
        HStack {
            Text("Active slots")
                .foregroundStyle(Palette.textMid)
            Spacer(minLength: 8)
            Text(verbatim: "\(store.activeCount) / \(store.list.count)")
                .monospacedDigit()
                .foregroundStyle(Palette.ivory)
        }
        .accessibilityElement(children: .combine)
    }
}
