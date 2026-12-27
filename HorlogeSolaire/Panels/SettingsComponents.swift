//
//  SettingsComponents.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI

/// Titre de rubrique des panneaux de réglages.
struct SettingsSectionTitle: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.textMid)
            .padding(.top, 4)
    }
}

/// Champ de saisie avec son libellé au-dessus.
struct SettingsField<Content: View>: View {
    let title: LocalizedStringKey
    let content: Content

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(Palette.textDim)
            content
        }
    }
}

/// Message d'erreur de saisie.
struct SettingsErrorText: View {
    let message: LocalizedStringKey

    init(_ message: LocalizedStringKey) {
        self.message = message
    }

    var body: some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(Color.red)
    }
}
