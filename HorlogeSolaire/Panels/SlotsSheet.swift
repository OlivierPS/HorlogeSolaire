//
//  SlotsSheet.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// La liste des slots, dans une sheet. Chaque modification passe par `ClockSlotStore` (jamais par
/// `UserDefaults` directement) : le magasin persiste la liste et choisit le slot à afficher si besoin.
/// Pour l’instant : lecture et activation (le dernier slot actif ne peut pas être désactivé).
struct SlotsSheet: View {
    /// L’identifiant du slot affiché dans la fenêtre qui a ouvert la sheet.
    let displayedID: String

    @Environment(ClockSlotStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Slots")
                    .font(.headline)
                    .foregroundStyle(Palette.ivory)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(.bordered)
                    .tint(Palette.gold)
            }
            .padding(16)
            Divider()
                .overlay(Palette.rule)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(store.list.slots) { slot in
                        SlotRow(slot: slot, isDisplayed: slot.id == displayedID)
                            .padding(.horizontal, 16)
                        Divider()
                            .overlay(Palette.rule)
                    }
                }
            }
        }
        .background(Palette.pageBackground)
        .foregroundStyle(Palette.ivory)
        .preferredColorScheme(.dark)
        #if os(macOS)
        .frame(minWidth: 360, minHeight: 420)
        #endif
    }
}

/// Une ligne : le nom du slot (et son type d’heure s’il porte un nom saisi), sa marque « affiché »,
/// son interrupteur d’activation.
private struct SlotRow: View {
    let slot: ClockSlot
    let isDisplayed: Bool

    @Environment(ClockSlotStore.self) private var store

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.displayTitle)
                    .fontWeight(isDisplayed ? .semibold : .regular)
                    .foregroundStyle(Palette.ivory)
                if slot.name != nil {
                    Text(String(localized: slot.timeType.defaultTitle))
                        .font(.footnote)
                        .foregroundStyle(Palette.textDim)
                }
            }
            .opacity(slot.isActive ? 1 : 0.55)
            Spacer(minLength: 8)
            if isDisplayed {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Palette.gold)
                    .accessibilityLabel("Displayed")
            }
            Toggle(slot.displayTitle, isOn: isActive)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(Palette.gold)
                .disabled(slot.isActive && store.activeCount <= 1)
        }
        .padding(.vertical, 4)
    }

    private var isActive: Binding<Bool> {
        Binding(
            get: { slot.isActive },
            set: { store.setActive($0, id: slot.id) })
    }
}

#Preview {
    SlotsSheet(displayedID: "slot01")
        .environment(ClockSlotStore(defaults: UserDefaults(suiteName: "preview.SlotsSheet")!))
}
