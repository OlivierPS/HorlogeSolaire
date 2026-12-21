//
//  ClockCommands.swift
//  HorlogeSolaire
//

import SwiftUI

/// Actions que la fenêtre de l’horloge met à disposition de la barre de menus (macOS et iPadOS).
/// `ClockScreen` les publie avec `focusedSceneValue` ; `ClockCommands` les lit.
struct ClockActions {
    var nextDial: () -> Void
    var previousDial: () -> Void
    var toggleSettings: () -> Void
    var toggleDetails: () -> Void
    var isDetailsOpen: Bool
}

extension FocusedValues {
    @Entry var clockActions: ClockActions?
}

/// Commandes de la barre de menus.
/// Les commandes sont désactivées quand aucune fenêtre d’horloge n’est active.
struct ClockCommands: Commands {
    @FocusedValue(\.clockActions) private var actions

    private var detailsTitle: LocalizedStringKey {
        actions?.isDetailsOpen == true ? "Hide Details" : "Show Details"
    }

    var body: some Commands {
        #if os(macOS)
        // Menu de l’app : « About » avec l’attribution GeoNames dans les crédits.
        CommandGroup(replacing: .appInfo) {
            Button("About \(AboutInfo.appName)") { AboutInfo.showAboutPanel() }
        }
        #endif
        // Menu de l’app : « Settings… » (⌘,), comme les autres apps Mac.
        CommandGroup(replacing: .appSettings) {
            Button("Settings…") { actions?.toggleSettings() }
                .keyboardShortcut(",", modifiers: .command)
                .disabled(actions == nil)
        }
        // Menu View.
        CommandGroup(after: .toolbar) {
            Button(detailsTitle) { actions?.toggleDetails() }
                .keyboardShortcut("i", modifiers: .command)
                .disabled(actions == nil)
        }
        // Menu Dial : ⌥⌘← et ⌥⌘→, indépendants de la disposition du clavier.
        CommandMenu("Dial") {
            Button("Next Dial") { actions?.nextDial() }
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
                .disabled(actions == nil)
            Button("Previous Dial") { actions?.previousDial() }
                .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
                .disabled(actions == nil)
        }
    }
}
