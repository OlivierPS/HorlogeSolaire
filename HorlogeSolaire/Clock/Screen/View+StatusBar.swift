//
//  View+StatusBar.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Aides de mise en page propres à l’écran de l’horloge.
extension View {
    /// iOS/iPadOS : masque la barre d’état système. No-op sur macOS.
    @ViewBuilder
    func hidesStatusBar(_ hidden: Bool) -> some View {
        #if os(iOS)
        self
            .statusBarHidden(hidden)
            .animation(.easeInOut(duration: 0.3), value: hidden)
        #else
        self
        #endif
    }

    /// iPad : ignore la safe area haute pour que la mise en page ne bouge pas quand la status bar apparaît.
    @ViewBuilder
    func stableTopInset() -> some View {
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .pad {
            self.ignoresSafeArea(.container, edges: .top)
        } else {
            self
        }
        #else
        self
        #endif
    }
}
