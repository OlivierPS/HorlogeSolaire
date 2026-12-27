//
//  PanelStyle.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI

extension View {
    /// Fond, bordure et marges communs aux panneaux latéraux.
    func panelStyle() -> some View {
        self
            .foregroundStyle(Palette.ivory)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.bezel.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.rule, lineWidth: 1))
    }

    func panelTitle() -> some View {
        self
            .font(.footnote.weight(.medium))
            .foregroundStyle(Palette.textDim)
    }

    /// Contenu qui défile dans un panneau. L’ascenseur se place dans la marge du panneau (15 pt, la largeur
    /// d’un rail macOS) et non par-dessus le contenu, qui garde la même largeur qu’en mode sans défilement.
    func panelScrolling() -> some View {
        ScrollView { self.padding(.trailing, 15) }
            .scrollBounceBehavior(.basedOnSize)
            .padding(.trailing, -15)
    }
}

/// Croix de fermeture d'un panneau : 28 pt visibles, zone tactile de 44 pt.
struct PanelCloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.textMid)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Palette.bezel.opacity(0.7)))
                .overlay(Circle().stroke(Palette.rule, lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(-8)
        .accessibilityLabel("Close")
    }
}
