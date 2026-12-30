//
//  ExplorationDetailsPanel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import SwiftUI
import SolarCore

/// Le panneau « détails » de l’exploration (bouton ⓘ pendant une exploration) : les repères du jour, en heure légale
/// du lieu affiché. Il montre autant de lignes que la hauteur le permet, de la plus essentielle à la plus anecdotique,
/// plutôt que de défiler : `ViewThatFits` retient la première variante qui tient.
struct ExplorationDetailsPanel: View {
    let details: ExplorationDetails

    /// Taille des lignes du tableau. Elle suit le réglage « Larger Text » (iOS, iPadOS) ; fixe sur Mac.
    @ScaledMetric(relativeTo: .subheadline) private var rowSize = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Details").panelTitle()
            ViewThatFits(in: .vertical) {
                rows(upTo: 6)
                rows(upTo: 5)
                rows(upTo: 4)
                rows(upTo: 3)
                rows(upTo: 2)
                rows(upTo: 1)
            }
        }
        .panelStyle()
        // Le panneau a une largeur de 300 pt en écran large : on limite la croissance du texte.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// Les lignes jusqu’au niveau donné. Ordre d’importance : midi solaire, écart vrai − légal, hauteur du Soleil,
    /// lever et coucher, durée du jour et de la nuit, durée des heures latines.
    private func rows(upTo level: Int) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 7) {
            row("Solar noon (legal time)", DetailFormat.clock(minutes: details.solarNoonMinutes), bold: true)
            if level >= 2 {
                row("True solar − legal", DetailFormat.offset(seconds: details.trueMinusLegalSeconds), bold: true)
            }
            if level >= 3 {
                row("Sun altitude", altitudeText)
            }
            if level >= 4 {
                row("Sunrise / sunset (legal time)", sunriseSunsetText)
            }
            if level >= 5 {
                row("Day / night length", dayNightText)
            }
            if level >= 6 {
                row("Latin hour duration (day / night)", latinDurationText)
            }
        }
    }

    private func row(_ label: LocalizedStringKey, _ value: String, bold: Bool = false) -> some View {
        GridRow {
            Text(label)
                .font(.system(size: rowSize))
                .foregroundStyle(Palette.textMid)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.system(size: rowSize, weight: bold ? .semibold : .regular))
                .monospacedDigit()
                .foregroundStyle(Palette.ivory)
                .lineLimit(1)
                .fixedSize()
                .gridColumnAlignment(.trailing)
        }
    }

    private var altitudeText: String {
        details.altitudeDeg.map { DetailFormat.altitude(degrees: $0) } ?? "—"
    }

    private var sunriseSunsetText: String {
        if case let .regular(sunrise, sunset, _, _, _, _) = details.daylight {
            return "\(DetailFormat.clock(minutes: sunrise)) / \(DetailFormat.clock(minutes: sunset))"
        }
        return "—"
    }

    private var dayNightText: String {
        switch details.daylight {
        case let .regular(_, _, day, night, _, _):
            "\(DetailFormat.duration(minutes: day)) / \(DetailFormat.duration(minutes: night))"
        case .polarDay: String(localized: "Polar day")
        case .noSunrise: String(localized: "No sunrise")
        case .unknown: "—"
        }
    }

    private var latinDurationText: String {
        if case let .regular(_, _, _, _, latinDay, latinNight) = details.daylight {
            return "\(latinDay) min / \(latinNight) min"
        }
        return "—"
    }
}

#Preview("Exploration details") {
    explorationDetailsPreview()
}

@MainActor
private func explorationDetailsPreview() -> some View {
    let input = PlaceRecord.greenwich.input(at: .now, timeType: .legal)
    let state = ClockCalculator.state(for: input)
    let details = TimeDetailsCalculator.details(for: state, input: input)
    let events = DayEvents.make(year: 2026, month: 12, day: 21, place: .greenwich)!
    return ExplorationDetailsPanel(details: ExplorationDetails.make(details: details, events: events))
        .frame(width: 300)
        .padding()
        .background(Palette.pageBackground)
}
