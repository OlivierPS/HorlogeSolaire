//
//  PanelSectionLabel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// Libellé d’une section ouvrable : le titre à gauche, un résumé facultatif à droite (près du chevron).
/// Le résumé rappelle la valeur d’un réglage ou d’une exploration quand la section est fermée.
/// Il est lu avec le titre par VoiceOver. Une couleur posée sur le résumé l’emporte sur la couleur par défaut.
struct PanelSectionLabel<Summary: View>: View {
    let title: LocalizedStringKey
    let summary: Summary

    init(_ title: LocalizedStringKey, @ViewBuilder summary: () -> Summary) {
        self.title = title
        self.summary = summary()
    }

    var body: some View {
        HStack(spacing: 8) {
            SettingsSectionTitle(title)
            Spacer(minLength: 8)
            summary
                .font(.subheadline)
                .foregroundStyle(Palette.textDim)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }
}

extension PanelSectionLabel where Summary == EmptyView {
    /// Libellé sans résumé.
    init(_ title: LocalizedStringKey) {
        self.init(title) { EmptyView() }
    }
}
