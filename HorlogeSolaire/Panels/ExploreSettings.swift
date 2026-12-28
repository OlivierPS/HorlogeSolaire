//
//  ExploreSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Onglet Explore : le lieu et le temps explorés. Rien n’y est enregistré dans le slot : l’exploration
/// est temporaire (voir `ClockScreen`). Deux sections ouvrables, dont l’état est mémorisé par fenêtre.
/// Fermée, une section signale qu’une exploration est active (nom du lieu, icône du calendrier).
struct ExploreSettings: View {
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?
    @Binding var timeExploration: TimeExploration?
    let timeZone: TimeZone

    @SceneStorage("panel.explore.place") private var placeOpen = true
    @SceneStorage("panel.explore.time") private var timeOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DisclosureGroup(isExpanded: $placeOpen) {
                PlaceSettings(memory: $memory, exploration: $exploration)
            } label: {
                placeLabel
            }
            Divider()
                .overlay(Palette.rule)
            DisclosureGroup(isExpanded: $timeOpen) {
                TimeSettings(timeExploration: $timeExploration, timeZone: timeZone)
            } label: {
                timeLabel
            }
        }
        .disclosureGroupStyle(PanelDisclosureStyle())
    }

    private var placeLabel: some View {
        HStack(spacing: 6) {
            SettingsSectionTitle("Place")
            if !placeOpen, let exploration {
                Text(exploration.label)
                    .font(.footnote)
                    .foregroundStyle(Palette.gold)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var timeLabel: some View {
        HStack(spacing: 6) {
            SettingsSectionTitle("Time")
            if !timeOpen, timeExploration != nil {
                Image(systemName: "calendar.badge.clock")
                    .font(.footnote)
                    .foregroundStyle(Palette.gold)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
