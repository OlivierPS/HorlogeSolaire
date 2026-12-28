//
//  FieldStyle.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI

extension View {
    func fieldStyle() -> some View {
        self
            .textFieldStyle(.plain)
            .padding(8)
            .foregroundStyle(Palette.ivory)
            .background(Palette.pageBackground.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
            .autocorrectionDisabled()
    }

    @ViewBuilder
    func numericKeyboard() -> some View {
        #if os(iOS)
        self.keyboardType(.numbersAndPunctuation)
        #else
        self
        #endif
    }
}

/// Ferme le clavier à l’écran (iOS). Sans effet sur macOS, qui n’a pas de clavier logiciel.
func hideKeyboard() {
    #if os(iOS)
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    #endif
}
