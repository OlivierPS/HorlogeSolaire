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

/// Clavier de l'horloge (macOS seulement pour l'instant) :
/// flèches gauche et droite pour changer de cadran, Esc pour fermer le panneau ouvert.
/// Ces touches sont laissées au champ de saisie lorsqu'un champ texte a le focus.
struct DialKeyboardNavigation: ViewModifier {
    let onStep: (Int) -> Void
    /// Appelé par Esc. Renvoie vrai si la touche a servi (un panneau s'est fermé), faux sinon.
    let onEscape: () -> Bool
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
            .onKeyPress(.escape) { escape() }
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

    private func escape() -> KeyPress.Result {
        if NSApp.keyWindow?.firstResponder is NSText { return .ignored }
        return onEscape() ? .handled : .ignored
    }
    #endif
}

extension View {
    func dialKeyboardNavigation(onStep: @escaping (Int) -> Void,
                                onEscape: @escaping () -> Bool) -> some View {
        modifier(DialKeyboardNavigation(onStep: onStep, onEscape: onEscape))
    }
}
