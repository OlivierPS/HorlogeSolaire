//
//  SlotsSheet.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers
import SolarCore

/// La liste des slots, dans une sheet. Chaque modification passe par `ClockSlotStore` (jamais par
/// `UserDefaults` directement) : le magasin persiste la liste et choisit le slot à afficher si besoin.
/// Pour l’instant : lecture, activation (le dernier slot actif ne peut pas être désactivé), renommage,
/// réordonnancement (l’ordre de la liste est celui du balayage), ajout, duplication et suppression.
///
/// La liste est un `ScrollView` et non un `List` : sur Mac, le premier clic sur un interrupteur dans
/// un `List` de sheet était perdu (cycle de mise à jour du tableau AppKit).
struct SlotsSheet: View {
    /// L’identifiant du slot affiché dans la fenêtre qui a ouvert la sheet.
    let displayedID: String
    /// Le nom du lieu de référence (Home location), rappelé dans l’éditeur de nom.
    let placeName: String

    @Environment(ClockSlotStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Le slot dont le nom est en cours de modification (un seul à la fois).
    @State private var editingID: String?
    /// Le slot dont la suppression attend confirmation.
    @State private var slotToDelete: ClockSlot?
    /// Le slot qui vient d’être ajouté : la liste défile jusqu’à lui, sans ouvrir l’éditeur de nom.
    @State private var addedID: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("Slots")
                    .font(.headline)
                    .foregroundStyle(Palette.ivory)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                newMenu
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(.bordered)
                    .tint(Palette.gold)
            }
            .padding(16)
            Divider()
                .overlay(Palette.rule)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        let slots = store.list.slots
                        ForEach(Array(slots.enumerated()), id: \.element.id) { index, slot in
                            SlotRow(slot: slot, isDisplayed: slot.id == displayedID,
                                    placeName: placeName, isEditing: editingID == slot.id,
                                    isFirst: index == 0, isLast: index == slots.count - 1,
                                    canDuplicate: store.list.canAdd,
                                    onRename: { editingID = slot.id },
                                    onDuplicate: { duplicate(slot) },
                                    onMove: { move(slot, by: $0) },
                                    onDelete: { slotToDelete = slot },
                                    onEditingDone: { editingID = nil },
                                    onDropSlot: { moveOnto(slot, droppedID: $0) })
                                .padding(.horizontal, 16)
                            Divider()
                                .overlay(Palette.rule)
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: editingID) { _, id in
                    if let id { proxy.scrollTo(id, anchor: .center) }
                }
                .onChange(of: addedID) { _, id in
                    guard let id else { return }
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                        proxy.scrollTo(id, anchor: .center)
                    }
                    addedID = nil
                }
            }
        }
        .background(Palette.pageBackground)
        .foregroundStyle(Palette.ivory)
        .preferredColorScheme(.dark)
        .alert("Delete this slot?",
               isPresented: Binding(get: { slotToDelete != nil },
                                    set: { if !$0 { slotToDelete = nil } }),
               presenting: slotToDelete) { slot in
            Button("Delete", role: .destructive) { delete(slot) }
            Button("Cancel", role: .cancel) {}
        } message: { slot in
            Text("“\(slot.displayTitle)” and its settings will be erased. This cannot be undone.")
        }
        #if os(macOS)
        .frame(minWidth: 360, minHeight: 420)
        #endif
    }

    /// « New » : un menu des préréglages (SlotPresets.json) ; à défaut, des types d’heure.
    /// Grisé au plafond du nombre de slots.
    private var newMenu: some View {
        Menu {
            let presets = SlotPresetCatalog.bundled.presets
            if presets.isEmpty {
                ForEach(TimeType.allCases, id: \.self) { type in
                    Button(String(localized: type.defaultTitle)) { add(type) }
                }
            } else {
                ForEach(presets) { preset in
                    Button(preset.title) { add(preset) }
                }
            }
        } label: {
            Label("New", systemImage: "plus")
        }
        .menuIndicator(.hidden)
        .buttonStyle(.bordered)
        .tint(Palette.gold)
        .fixedSize()
        .disabled(!store.list.canAdd)
        .accessibilityLabel("New slot")
        .accessibilityHint(store.list.canAdd
                           ? Text(verbatim: "")
                           : Text("Maximum of \(ClockSlotList.maxCount) slots"))
    }

    /// Ajoute un slot du type choisi, à la fin de la liste, et défile jusqu’à lui.
    private func add(_ type: TimeType) {
        guard let slot = store.add(timeType: type) else { return }
        didAdd(slot)
    }

    /// Ajoute un slot d’après un préréglage, à la fin de la liste, et défile jusqu’à lui. Le slot porte déjà
    /// le nom du préréglage : l’utilisateur ouvre lui-même l’éditeur (« Rename… ») s’il veut le changer.
    private func add(_ preset: SlotPreset) {
        guard let slot = store.add(preset: preset) else { return }
        didAdd(slot)
    }

    /// Fait défiler la liste jusqu’au slot ajouté et l’annonce à VoiceOver. Aucun éditeur ne s’ouvre.
    private func didAdd(_ slot: ClockSlot) {
        addedID = slot.id
        AccessibilityNotification.Announcement(String(localized: "Slot added")).post()
    }

    /// Duplique un slot (juste après lui), le nomme « <nom> copy » et ouvre son éditeur de nom.
    private func duplicate(_ source: ClockSlot) {
        guard let copy = store.duplicate(id: source.id) else { return }
        store.rename(id: copy.id, to: copyName(of: source))
        editingID = copy.id
    }

    /// « <nom> copy », le nom d’origine raccourci par « … » si le total dépasse la longueur maximale.
    private func copyName(of slot: ClockSlot) -> String {
        let base = slot.displayTitle
        let full = String(localized: "\(base) copy")
        let overflow = full.count - SlotNameEditor.maxLength
        guard overflow > 0, base.count > overflow + 1 else { return full }
        let shortened = String(base.prefix(base.count - overflow - 1))
            .trimmingCharacters(in: .whitespaces) + "…"
        return String(localized: "\(shortened) copy")
    }

    /// Supprime un slot et ses réglages (après confirmation). Si c’était le slot affiché, un autre s’affiche.
    private func delete(_ slot: ClockSlot) {
        if editingID == slot.id { editingID = nil }
        var removed = false
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            removed = store.remove(id: slot.id)
        }
        if removed {
            AccessibilityNotification.Announcement(String(localized: "Slot deleted")).post()
        }
    }

    /// Dépose le slot `droppedID` sur `target` : il prend sa place (voir `ClockSlotList.move(id:onto:)`),
    /// et VoiceOver annonce sa nouvelle position.
    private func moveOnto(_ target: ClockSlot, droppedID: String) {
        guard droppedID != target.id else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            _ = store.move(id: droppedID, onto: target.id)
        }
        guard let position = store.list.index(of: droppedID) else { return }
        AccessibilityNotification.Announcement(
            String(localized: "Position \(position + 1) of \(store.list.count)")).post()
    }

    /// Déplace un slot d’un cran (`step` : -1 vers le haut, 1 vers le bas) et annonce sa nouvelle position.
    private func move(_ slot: ClockSlot, by step: Int) {
        guard let index = store.list.index(of: slot.id) else { return }
        let target = index + step
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            _ = store.move(id: slot.id, to: target)
        }
        AccessibilityNotification.Announcement(
            String(localized: "Position \(target + 1) of \(store.list.count)")).post()
    }
}

/// Une ligne : le nom du slot (et, dessous, son type d’heure s’il porte un nom saisi, et son lieu s’il a le sien),
/// sa marque « affiché »,
/// son interrupteur d’activation, son menu d’actions. En édition, l’éditeur de nom s’ouvre dessous.
private struct SlotRow: View {
    let slot: ClockSlot
    let isDisplayed: Bool
    let placeName: String
    let isEditing: Bool
    let isFirst: Bool
    let isLast: Bool
    /// Faux au plafond du nombre de slots.
    let canDuplicate: Bool
    let onRename: () -> Void
    let onDuplicate: () -> Void
    /// -1 : monter d’un cran ; 1 : descendre d’un cran.
    let onMove: (Int) -> Void
    let onDelete: () -> Void
    let onEditingDone: () -> Void
    /// Un slot est déposé sur cette ligne (son identifiant).
    let onDropSlot: (String) -> Void

    @Environment(ClockSlotStore.self) private var store

    /// Vrai pendant qu’un slot glissé survole cette ligne.
    @State private var isDropTargeted = false

    /// Zone de toucher du bouton d’actions : 44 pt sur iOS (HIG), plus compacte sur Mac.
    private var actionsSize: CGFloat {
        #if os(iOS)
        44
        #else
        28
        #endif
    }

    /// Le modèle refuse de supprimer le dernier slot, et le seul slot actif.
    private var canDelete: Bool {
        store.list.count > 1 && !(slot.isActive && store.activeCount <= 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(slot.displayTitle)
                        .fontWeight(isDisplayed ? .semibold : .regular)
                        .foregroundStyle(Palette.ivory)
                    if let subtitle = slot.managementSubtitle {
                        Text(subtitle)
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
                Menu {
                    Button("Rename…", systemImage: "pencil", action: onRename)
                    Button("Duplicate", systemImage: "plus.square.on.square", action: onDuplicate)
                        .disabled(!canDuplicate)
                    Divider()
                    Button("Move up", systemImage: "arrow.up") { onMove(-1) }
                        .disabled(isFirst)
                    Button("Move down", systemImage: "arrow.down") { onMove(1) }
                        .disabled(isLast)
                    Divider()
                    Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
                        .disabled(!canDelete)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .imageScale(.large)
                        .frame(minWidth: actionsSize, minHeight: actionsSize)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .accessibilityLabel("Actions for \(slot.displayTitle)")
            }
            .contentShape(Rectangle())
            .draggable(SlotDragItem(id: slot.id)) {
                SlotDragPreview(title: slot.displayTitle, subtitle: slot.managementSubtitle)
            }
            if isEditing {
                SlotNameEditor(slot: slot, placeName: slot.place?.label ?? placeName, onDone: onEditingDone)
            }
        }
        .padding(.vertical, 4)
        .background(isDropTargeted ? Palette.gold.opacity(0.18) : Color.clear)
        .onDrop(of: [.slotDragItem],
                delegate: SlotDropDelegate(isTargeted: $isDropTargeted, onDrop: onDropSlot))
    }

    private var isActive: Binding<Bool> {
        Binding(
            get: { slot.isActive },
            set: { store.setActive($0, id: slot.id) })
    }
}

/// Le dépôt d’un slot sur une ligne. Un `DropDelegate` plutôt que `dropDestination` : il permet de
/// proposer l’opération « déplacer » (`DropProposal(operation: .move)`), donc pas de croix verte de copie
/// sur Mac ; et il n’est pas déprécié. Le contenu est chargé dans `performDrop`, pas avant.
private struct SlotDropDelegate: DropDelegate {
    @Binding var isTargeted: Bool
    let onDrop: (String) -> Void

    func validateDrop(info: DropInfo) -> Bool {
        info.hasItemsConforming(to: [.slotDragItem])
    }

    func dropEntered(info: DropInfo) { isTargeted = true }

    func dropExited(info: DropInfo) { isTargeted = false }

    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }

    func performDrop(info: DropInfo) -> Bool {
        isTargeted = false
        guard let provider = info.itemProviders(for: [.slotDragItem]).first else { return false }
        _ = provider.loadTransferable(type: SlotDragItem.self) { result in
            guard case .success(let item) = result else { return }
            Task { @MainActor in onDrop(item.id) }
        }
        return true
    }
}

/// L’éditeur du nom d’un slot : un champ, un mémento de ce que le slot est aujourd’hui (le nom est un
/// texte libre : c’est à l’utilisateur d’en garder la cohérence), puis Cancel et Rename.
/// Un nom vide redonne le nom par défaut du type d’heure (voir `ClockSlot.normalizedName`).
private struct SlotNameEditor: View {
    /// Longueur maximale d’un nom : il doit tenir sous le cadran et dans une ligne de la liste.
    static let maxLength = 40

    let slot: ClockSlot
    let placeName: String
    let onDone: () -> Void

    @Environment(ClockSlotStore.self) private var store
    @State private var draft: String
    @FocusState private var isFocused: Bool

    init(slot: ClockSlot, placeName: String, onDone: @escaping () -> Void) {
        self.slot = slot
        self.placeName = placeName
        self.onDone = onDone
        _draft = State(initialValue: slot.name ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            field
            reminder
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                Button("Cancel", action: onDone)
                Button("Done", action: commit)
                    .fontWeight(.semibold)
            }
            .buttonStyle(.bordered)
            .tint(Palette.gold)
        }
        .padding(.bottom, 4)
        .onAppear { isFocused = true }
    }

    private var field: some View {
        let field = TextField("Name", text: $draft,
                              prompt: Text(String(localized: slot.timeType.defaultTitle)))
            .textFieldStyle(.roundedBorder)
            .focused($isFocused)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .onSubmit(commit)
            .onChange(of: draft) { _, new in
                if new.count > Self.maxLength { draft = String(new.prefix(Self.maxLength)) }
            }
        #if os(macOS)
        return field.onExitCommand(perform: onDone)
        #else
        return field
        #endif
    }

    private var reminder: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("About this slot")
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.textDim)
                Spacer(minLength: 8)
                Button("Use as name", action: useSummary)
                    .buttonStyle(.borderless)
                    .tint(Palette.gold)
                    .padding(.vertical, 6)
                    .disabled(draft == summary)
            }
            line("Time type", String(localized: slot.timeType.defaultTitle))
            line("Place", placeName)
        }
        .font(.footnote)
    }

    private func line(_ label: LocalizedStringKey, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(label)
                .foregroundStyle(Palette.textDim)
            Text(value)
                .foregroundStyle(Palette.textMid)
        }
        .accessibilityElement(children: .combine)
    }

    /// « Type d’heure · lieu », le lieu raccourci par « … » si le total dépasse `maxLength`.
    private var summary: String {
        let type = String(localized: slot.timeType.defaultTitle)
        let separator = " · "
        guard !placeName.isEmpty else { return type }
        let room = Self.maxLength - type.count - separator.count
        guard room > 1 else { return String(type.prefix(Self.maxLength)) }
        let place = placeName.count > room
            ? String(placeName.prefix(room - 1)).trimmingCharacters(in: .whitespaces) + "…"
            : placeName
        return type + separator + place
    }

    /// Remplace le champ par le résumé. Rien n’est enregistré avant « Rename » : « Cancel » rend l’ancien nom.
    private func useSummary() {
        draft = summary
        isFocused = true
    }

    private func commit() {
        if ClockSlot.normalizedName(draft) != slot.name {
            store.rename(id: slot.id, to: draft)
        }
        onDone()
    }
}

#Preview {
    SlotsSheet(displayedID: "slot01", placeName: "Genève")
        .environment(ClockSlotStore(defaults: UserDefaults(suiteName: "preview.SlotsSheet")!))
}
