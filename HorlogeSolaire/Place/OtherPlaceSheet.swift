//
//  OtherPlaceSheet.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import SwiftUI
import SolarCore

/// La feuille « Other place » : la zone de saisie des lieux (avec « Go ») et « Add to places ». « Go » affiche le
/// lieu et ferme la feuille (l’appelant s’en charge) ; « Add to places » laisse la feuille ouverte, et son message
/// (« This place is already in your list. ») confirme l’ajout. La saisie (`draft`) appartient à l’appelant : elle
/// survit à la fermeture. Sur iOS, la feuille a deux hauteurs (moyenne et grande) pour laisser voir l’horloge.
struct OtherPlaceSheet: View {
    @Binding var draft: PlaceDraft
    @Binding var memory: PlaceMemory
    /// Le lieu affiché sur l’horloge : « Go » est grisé quand la saisie lui est identique.
    let shown: PlaceRecord
    let onGo: (PlaceRecord) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Other place").panelTitle()
                Spacer()
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    PlaceEntryZone(draft: $draft, shown: shown, onGo: onGo, offersMyLocation: false,
                                   add: PlaceEntryAdd(refusal: { memory.refusal(adding: $0) },
                                                      perform: { _ = memory.add($0) }))
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .padding(16)
        #if os(macOS)
        .frame(minWidth: 340, idealWidth: 400, minHeight: 460, idealHeight: 560)
        #endif
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    @Previewable @State var draft = PlaceDraft()
    @Previewable @State var memory = PlaceMemory(main: PlaceStore.defaultPlace)
    OtherPlaceSheet(draft: $draft, memory: $memory, shown: PlaceStore.defaultPlace, onGo: { _ in })
}
