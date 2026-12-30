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
/// Details ne s’affiche que sur demande (bouton ⓘ), jamais automatiquement.
/// La place de la colonne dans la mise en page (largeur, transition) est décidée par l’appelant.
struct PanelColumn: View {
    /// Les panneaux ouverts : Details (en haut) et/ou Settings.
    let panels: Set<SidePanel>
    /// Les détails du temps ; nil tant que Details n’est pas ouvert (ils ne se calculent alors pas).
    let details: TimeDetails?
    /// Les valeurs du panneau d’exploration, pendant une exploration ; nil sinon (le panneau est alors `DetailsPanel`).
    let explorationDetails: ExplorationDetails?
    /// Hauteur maximale de Details : il montre moins de lignes plutôt que de défiler.
    let detailsMaxHeight: CGFloat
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
            if panels.contains(.details) {
                if let explorationDetails {
                    ExplorationDetailsPanel(details: explorationDetails)
                        .frame(maxHeight: detailsMaxHeight)
                } else if let details {
                    DetailsPanel(details: details,
                                 onClose: nil)
                }
            }
            if panels.contains(.settings) {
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
