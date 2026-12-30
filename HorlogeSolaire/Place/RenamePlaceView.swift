//
//  RenamePlaceView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import SwiftUI

/// Le popover de renommage d’un lieu mémorisé, ancré à son bouton : un champ, « Cancel » et « Done ».
/// Le nom est obligatoire (il sert d’étiquette au bouton) : « Done » est grisé tant qu’il est vide.
/// Sur iPhone, le popover reste un popover (`presentationCompactAdaptation`) : il ne masque pas l’horloge.
struct RenamePlaceView: View {
    let onDone: (String) -> Void

    @State private var text: String
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    init(name: String, onDone: @escaping (String) -> Void) {
        _text = State(initialValue: name)
        self.onDone = onDone
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rename place").panelTitle()
            TextField("Name", text: $text)
                .fieldStyle()
                .focused($focused)
                .onSubmit(done)
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Done", action: done)
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmed.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 280)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
        .presentationCompactAdaptation(.popover)
        .onAppear { focused = true }
    }

    private func done() {
        guard !trimmed.isEmpty else { return }
        onDone(trimmed)
        dismiss()
    }
}

#Preview {
    RenamePlaceView(name: "Sydney", onDone: { _ in })
}
