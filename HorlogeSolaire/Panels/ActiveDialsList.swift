//
//  ActiveDialsList.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import SwiftUI
import SolarCore

/// Liste des slots, chacun activable ou désactivable. Le dernier slot actif ne peut pas être désactivé.
struct ActiveDialsList: View {
    @Environment(ClockSlotStore.self) private var store

    var body: some View {
        let slots = store.list.slots
        let activeCount = store.activeCount
        SettingsField("Active dials") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(slots) { slot in
                    Toggle(isOn: binding(for: slot)) {
                        Text(slot.displayTitle)
                    }
                    .disabled(slot.isActive && activeCount <= 1)
                }
            }
            .toggleStyle(.trailingSwitch)
            .tint(Palette.gold)
        }
    }

    private func binding(for slot: ClockSlot) -> Binding<Bool> {
        Binding(
            get: { store.list.slot(id: slot.id)?.isActive ?? false },
            set: { on in store.setActive(on, id: slot.id) })
    }
}
