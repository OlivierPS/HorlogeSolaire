//
//  PanelColumn.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// La colonne des panneaux latéraux : Details et/ou Settings.
///
/// En exploration (lieu ou temps), Details accompagne Settings pour voir les écarts,
/// s’il y a assez de place (`autoDetails`). Sinon, le bouton ⓘ le montre à la place de Settings.
/// La place de la colonne dans la mise en page (largeur, transition) est décidée par l’appelant.
struct PanelColumn: View {
    let panel: SidePanel
    let details: TimeDetails
    /// Vrai quand la hauteur disponible suffit pour montrer Details en plus de Settings.
    let autoDetails: Bool
    let isExploring: Bool
    let isTimeFixed: Bool
    /// Le slot affiché dans la fenêtre : c’est lui que les onglets Look et Display modifient.
    let slot: ClockSlot
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?
    @Binding var timeExploration: TimeExploration?
    let timeZone: TimeZone
    @Binding var settingsTab: SettingsTab
    /// Ferme le panneau (geste « Escape » de VoiceOver).
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if panel == .details || (autoDetails && (isExploring || isTimeFixed)) {
                DetailsPanel(details: details,
                             onClose: nil)
            }
            if panel == .settings {
                SettingsPanel(slot: slot, memory: $memory, exploration: $exploration,
                              timeExploration: $timeExploration,
                              timeZone: timeZone,
                              tab: $settingsTab)
            }
        }
        // Un tap dans un panneau ne le ferme pas : il ne remonte pas au tap de l’écran.
        .contentShape(Rectangle())
        .onTapGesture {}
        // VoiceOver (geste « Escape ») : ferme le panneau.
        .accessibilityAction(.escape) { onClose() }
    }
}
