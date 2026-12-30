//
//  SlotDragItem.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers

extension UTType {
    /// Le type du glisser-déposer d’un slot, déclaré dans `Info.plist` (`UTExportedTypeDeclarations`).
    nonisolated static let slotDragItem = UTType(exportedAs: "ch.legerement-serieux.horlogesolaire.slot")
}

/// Ce qui voyage pendant le glisser-déposer d’un slot : son seul identifiant. La représentation reste dans
/// le processus de l’app (`.ownProcess`) : rien n’est proposé aux autres apps (Notes, TextEdit, etc.).
nonisolated struct SlotDragItem: Codable, Hashable, Sendable, Transferable {
    let id: String

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .slotDragItem).visibility(.ownProcess)
    }
}

/// L’aperçu qui suit le pointeur ou le doigt : le titre du slot et, dessous, son sous-titre de gestion.
/// Ni l’interrupteur ni le menu de la ligne.
struct SlotDragPreview: View {
    let title: String
    let subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .foregroundStyle(Palette.ivory)
            if let subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(Palette.textDim)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Palette.pageBackground, in: RoundedRectangle(cornerRadius: 8))
    }
}

/// Le dépôt d’un slot sur une ligne. Un `DropDelegate` plutôt que `dropDestination` : il permet de
/// proposer l’opération « déplacer » (`DropProposal(operation: .move)`), donc pas de croix verte de copie
/// sur Mac ; et il n’est pas déprécié. Le contenu est chargé dans `performDrop`, pas avant.
struct SlotDropDelegate: DropDelegate {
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
