//
//  SlotsSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers
import SolarCore

/// Onglet Slots : la liste des slots actifs (un tap affiche le slot) et le bouton qui ouvre la gestion
/// des slots dans une sheet. Cette vue n’observe pas le magasin : elle présente la sheet, et ne doit pas
/// être recalculée à chaque changement de la liste pendant que la sheet est ouverte
/// (la liste est dans `ActiveSlotsList`).
struct SlotsSettings: View {
    /// L’identifiant du slot affiché dans cette fenêtre.
    let displayedID: String
    /// Le nom du lieu de référence (Home location), rappelé dans l’éditeur de nom d’un slot.
    let placeName: String

    @State private var showsSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ActiveSlotsList(displayedID: displayedID)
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

/// Les slots actifs, dans l’ordre du balayage : un tap affiche le slot dans cette fenêtre.
/// Seul le nom est montré : c’est ce que l’utilisateur a choisi d’y mettre.
private struct ActiveSlotsList: View {
    let displayedID: String

    @Environment(ClockSlotStore.self) private var store
    @Environment(\.showSlot) private var showSlot
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// La ligne qu’un slot glissé survole (une seule à la fois).
    @State private var targetedID: String?

    /// Hauteur d’une ligne : 44 pt sur iOS (HIG), plus compacte sur Mac.
    private var rowHeight: CGFloat {
        #if os(iOS)
        44
        #else
        28
        #endif
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Active slots")
                    .foregroundStyle(Palette.textMid)
                Spacer(minLength: 8)
                Text(verbatim: "\(store.activeCount) / \(store.list.count)")
                    .monospacedDigit()
                    .foregroundStyle(Palette.ivory)
            }
            .accessibilityElement(children: .combine)
            .padding(.bottom, 4)
            ForEach(store.list.activeSlots) { slot in
                Divider()
                    .overlay(Palette.rule)
                row(slot)
            }
        }
    }

    private func row(_ slot: ClockSlot) -> some View {
        let isDisplayed = slot.id == displayedID
        let actives = store.list.activeSlots
        let position = actives.firstIndex { $0.id == slot.id }
        let above = position.flatMap { $0 > 0 ? actives[$0 - 1] : nil }
        let below = position.flatMap { $0 < actives.count - 1 ? actives[$0 + 1] : nil }
        return Button { showSlot(slot) } label: {
            HStack(spacing: 8) {
                Text(slot.displayTitle)
                    .fontWeight(isDisplayed ? .semibold : .regular)
                    .foregroundStyle(Palette.ivory)
                    .lineLimit(2)
                Spacer(minLength: 8)
                if isDisplayed {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Palette.gold)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Displays this slot.")
        .accessibilityAddTraits(isDisplayed ? .isSelected : [])
        .accessibilityActions {
            if let above { Button("Move up") { moveOnto(above, droppedID: slot.id) } }
            if let below { Button("Move down") { moveOnto(below, droppedID: slot.id) } }
        }
        .draggable(SlotDragItem(id: slot.id)) {
            SlotDragPreview(title: slot.displayTitle, subtitle: nil)
        }
        .background(targetedID == slot.id ? Palette.gold.opacity(0.18) : Color.clear)
        .onDrop(of: [.slotDragItem],
                delegate: SlotDropDelegate(isTargeted: targeted(slot),
                                           onDrop: { moveOnto(slot, droppedID: $0) }))
    }

    /// Le survol de la ligne du slot, sous forme de `Binding` pour le `DropDelegate`.
    private func targeted(_ slot: ClockSlot) -> Binding<Bool> {
        Binding(get: { targetedID == slot.id },
                set: { isOver in
                    if isOver { targetedID = slot.id } else if targetedID == slot.id { targetedID = nil }
                })
    }

    /// Dépose le slot `droppedID` sur `target` : il prend sa place dans la liste complète (voir
    /// `ClockSlotList.move(id:onto:)`) ; les slots inactifs gardent leur ordre relatif. VoiceOver annonce
    /// la position dans le balayage, c’est-à-dire parmi les slots actifs.
    private func moveOnto(_ target: ClockSlot, droppedID: String) {
        guard droppedID != target.id else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            _ = store.move(id: droppedID, onto: target.id)
        }
        guard let position = store.list.activeSlots.firstIndex(where: { $0.id == droppedID }) else { return }
        AccessibilityNotification.Announcement(
            String(localized: "Position \(position + 1) of \(store.activeCount)")).post()
    }
}
