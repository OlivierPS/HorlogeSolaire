//
//  PanelDisclosureStyle.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// Section ouvrable des panneaux : titre à gauche, chevron à droite, toute la ligne est le bouton.
/// Même rendu sur Mac et sur iOS (le style par défaut diffère, et retire le contenu sur Mac).
/// À utiliser avec `.disclosureGroupStyle(PanelDisclosureStyle())`.
struct PanelDisclosureStyle: DisclosureGroupStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    configuration.isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    configuration.label
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.textDim)
                        .rotationEffect(.degrees(configuration.isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityValue(configuration.isExpanded ? Text("Expanded") : Text("Collapsed"))

            // Le contenu reste dans la hiérarchie, même replié : une saisie en cours n’est pas perdue.
            // Replié, il n’a plus de hauteur, plus d’opacité, et il est exclu du clavier et de VoiceOver.
            configuration.content
                .padding(.top, 10)
                .frame(height: configuration.isExpanded ? nil : 0, alignment: .top)
                .clipped()
                .opacity(configuration.isExpanded ? 1 : 0)
                .disabled(!configuration.isExpanded)
                .accessibilityHidden(!configuration.isExpanded)
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        DisclosureGroup(isExpanded: .constant(true)) {
            Text(verbatim: "Contenu de la section ouverte")
        } label: {
            SettingsSectionTitle("Place")
        }
        Divider().overlay(Palette.rule)
        DisclosureGroup(isExpanded: .constant(false)) {
            Text(verbatim: "Contenu caché")
        } label: {
            SettingsSectionTitle("Time")
        }
    }
    .disclosureGroupStyle(PanelDisclosureStyle())
    .padding(16)
    .frame(width: 300)
    .foregroundStyle(Palette.ivory)
    .background(Palette.pageBackground)
}
