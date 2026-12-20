//
//  DialKeyboardNavigation.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Flèches gauche et droite du clavier pour changer de cadran (macOS seulement pour l'instant).
/// Les flèches sont laissées au champ de saisie lorsqu'un champ texte a le focus.
struct DialKeyboardNavigation: ViewModifier {
    let onStep: (Int) -> Void
    #if os(macOS)
    @FocusState private var hasFocus: Bool
    #endif

    func body(content: Content) -> some View {
        #if os(macOS)
        content
            .focusable()
            .focused($hasFocus)
            .focusEffectDisabled()
            .onKeyPress(.leftArrow) { step(-1) }
            .onKeyPress(.rightArrow) { step(1) }
            .onAppear { hasFocus = true }
        #else
        content
        #endif
    }

    #if os(macOS)
    private func step(_ direction: Int) -> KeyPress.Result {
        // L'éditeur d'un champ texte est un NSText : les flèches lui reviennent.
        if NSApp.keyWindow?.firstResponder is NSText { return .ignored }
        onStep(direction)
        return .handled
    }
    #endif
}

extension View {
    func dialKeyboardNavigation(onStep: @escaping (Int) -> Void) -> some View {
        modifier(DialKeyboardNavigation(onStep: onStep))
    }
}
