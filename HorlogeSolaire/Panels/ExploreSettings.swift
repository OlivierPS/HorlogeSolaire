//
//  ExploreSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Onglet Explore : le lieu et le temps explorés. Rien n’y est enregistré dans le slot : l’exploration
/// est temporaire (voir `ClockScreen`). Deux sections ouvrables, dont une seule est ouverte à la fois
/// (l’état est mémorisé par fenêtre), toutes deux fermées au départ, et chaque fois qu’on ouvre l’onglet
/// tant qu’aucune exploration n’est active.
/// Fermée, une section signale qu’une exploration est active (nom du lieu, icône du calendrier).
struct ExploreSettings: View {
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?
    @Binding var timeExploration: TimeExploration?
    let timeZone: TimeZone
    /// Le lieu du slot affiché (le sien, sinon Home) : le lieu normal de l’horloge, hors exploration.
    let slotPlace: PlaceRecord

    /// Les sections ouvrables d’Explore : une seule est ouverte à la fois (accordéon), comme dans Look.
    private enum ExploreSection: String {
        case place, time
    }

    /// La section ouverte (chaîne vide : aucune, le défaut), mémorisée par fenêtre.
    @SceneStorage("panel.explore.open") private var openSection = ""
    @Environment(\.panelScroll) private var panelScroll

    private var placeOpen: Bool { openSection == ExploreSection.place.rawValue }
    private var timeOpen: Bool { openSection == ExploreSection.time.rawValue }

    /// L’état d’une section ouvrable. Ouvrir une section referme celle qui était ouverte ;
    /// toucher la section ouverte la referme, et toutes les sections peuvent être fermées.
    private func isOpen(_ section: ExploreSection) -> Binding<Bool> {
        Binding(
            get: { openSection == section.rawValue },
            set: { openSection = $0 ? section.rawValue : "" })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DisclosureGroup(isExpanded: isOpen(.place)) {
                PlaceSettings(memory: $memory, exploration: $exploration, slotPlace: slotPlace)
            } label: {
                PanelSectionLabel("Place") {
                    if !placeOpen, let exploration {
                        Text(exploration.label)
                            .foregroundStyle(Palette.gold)
                    }
                }
                .id(ExploreSection.place)
            }
            Divider()
                .overlay(Palette.rule)
            DisclosureGroup(isExpanded: isOpen(.time)) {
                TimeSettings(timeExploration: $timeExploration, timeZone: timeZone,
                             place: exploration ?? slotPlace)
            } label: {
                PanelSectionLabel("Time") {
                    if !timeOpen, timeExploration != nil {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundStyle(Palette.gold)
                            .accessibilityHidden(true)
                    }
                }
                .id(ExploreSection.time)
            }
        }
        .disclosureGroupStyle(PanelDisclosureStyle())
        .onAppear {
            // L’onglet est recréé à chaque ouverture : hors exploration, on repart des deux sections fermées.
            if !openSection.isEmpty, exploration == nil, timeExploration == nil { openSection = "" }
        }
        .onChange(of: openSection) { _, section in
            guard let target = ExploreSection(rawValue: section) else { return }
            // Après l’animation d’ouverture et de fermeture (0,2 s) : la mise en page est alors stable.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                guard openSection == section else { return }
                panelScroll(target)
            }
        }
    }
}
