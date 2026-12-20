//
//  DetailsPanel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Détails des échelles de temps : de l'heure civile à l'heure solaire vraie, puis le Soleil.
struct DetailsPanel: View {
    let details: TimeDetails
    var onClose: (() -> Void)? = nil

    /// Taille des lignes du tableau. Elle suit le réglage « Larger Text » (iOS, iPadOS) ; fixe sur Mac.
    @ScaledMetric(relativeTo: .subheadline) private var rowSize = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Details").panelTitle()
                Spacer(minLength: 0)
                if let onClose { PanelCloseButton(action: onClose) }
            }
            ViewThatFits(in: .vertical) {
                rows
                ScrollView { rows }
                    .scrollBounceBehavior(.basedOnSize)
            }
        }
        .panelStyle()
        // Le panneau a une largeur de 300 pt en écran large : on limite la croissance du texte.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var rows: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 7) {
            row("Civil time", DetailFormat.clock(seconds: details.civilSeconds), bold: true)
            separator
            row("Mean solar time deviation", DetailFormat.offset(seconds: details.meanMinusCivilSeconds))
            row("Equation of time", DetailFormat.offset(seconds: details.equationOfTimeSeconds))
            row("True solar − civil", DetailFormat.offset(seconds: details.trueMinusCivilSeconds), bold: true)
            row("True solar time", DetailFormat.clock(seconds: details.trueSolarSeconds), bold: true)
            separator
            row("Sun altitude", altitudeText)
            row(sunriseSunsetLabel, sunriseSunsetText)
            row("Day length", dayLengthText)
            row("Latin hour duration (day / night)", latinDurationText)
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

    private var separator: some View {
        Divider()
            .overlay(Palette.rule)
            .gridCellColumns(2)
    }

    private var sunriseSunsetLabel: LocalizedStringKey {
        switch details.reference {
        case .civil: "Sunrise / sunset (legal time)"
        case .meanSolar: "Sunrise / sunset (mean solar time)"
        case .trueSolar: "Sunrise / sunset (true solar time)"
        }
    }

    private var altitudeText: String {
        details.altitudeDeg.map { DetailFormat.altitude(degrees: $0) } ?? "—"
    }

    private var sunriseSunsetText: String {
        if case let .regular(rise, set, _, _, _) = details.sun {
            return "\(DetailFormat.clock(minutes: rise)) / \(DetailFormat.clock(minutes: set))"
        }
        return "—"
    }

    private var dayLengthText: String {
        switch details.sun {
        case let .regular(_, _, length, _, _): DetailFormat.duration(minutes: length)
        case .polarDay: String(localized: "Polar day")
        case .noSunrise: String(localized: "No sunrise")
        case .unknown: "—"
        }
    }

    private var latinDurationText: String {
        if case let .regular(_, _, _, day, night) = details.sun {
            return "\(day) min / \(night) min"
        }
        return "—"
    }
}

#Preview("Details, true solar") {
    detailsPreview(.trueSolar)
}

#Preview("Details, legal time") {
    detailsPreview(.legal)
}

@MainActor
private func detailsPreview(_ dial: DialKind) -> some View {
    let input = PlaceRecord.greenwich.input(at: .now, dial: dial, night: .civil)
    let state = ClockCalculator.state(for: input)
    return DetailsPanel(details: TimeDetailsCalculator.details(for: state, input: input))
        .frame(width: 300)
        .padding()
        .background(Palette.pageBackground)
}
