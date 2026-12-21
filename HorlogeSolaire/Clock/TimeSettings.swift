//
//  TimeSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI
import SolarCore

/// Exploration dans le temps : date et heure choisies à la main, ou instants remarquables.
/// Changer la date laisse l’horloge tourner ; changer l’heure la fige. « Back to now » remet tout à zéro.
/// `timeZone` est le fuseau du lieu de référence : toutes les heures murales sont exprimées dans ce fuseau.
struct TimeSettings: View {
    @Binding var timeExploration: TimeExploration?
    let timeZone: TimeZone

    /// Date et heure murales affichées par les sélecteurs : celles de l’exploration, sinon l’heure actuelle.
    private var shown: TimeExploration {
        (timeExploration ?? .current(in: timeZone)).displayed(reference: timeZone)
    }

    /// Modifie une composante à partir de l’état affiché. La date seule laisse l’horloge tourner ;
    /// l’heure la fige (voir `settingTime(from:)`).
    private func change(_ update: (TimeExploration) -> TimeExploration) {
        let base = shown
        withAnimation(.easeInOut(duration: 0.3)) {
            timeExploration = update(base)
        }
    }

    private var dateSelection: Binding<Date> {
        Binding(
            get: { shown.wall },
            set: { picked in change { $0.settingDay(from: picked) } })
    }

    private var timeSelection: Binding<Date> {
        Binding(
            get: { shown.wall },
            set: { picked in change { $0.settingTime(from: picked) } })
    }

    /// Année des presets : celle de la date choisie, sinon l’année courante dans le fuseau du lieu.
    private var year: Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeExploration == nil ? timeZone : .gmt
        return calendar.component(.year, from: timeExploration?.wall ?? .now)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            presetMenu
            SettingsField("Date") {
                DatePicker("Date", selection: dateSelection, displayedComponents: .date)
                    .labelsHidden()
                    .environment(\.timeZone, .gmt)
            }
            SettingsField("Civil time") {
                DatePicker("Civil time", selection: timeSelection, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .environment(\.timeZone, .gmt)
            }
            if let timeExploration {
                if timeExploration.timeFixed {
                    Text("The clock is frozen at this legal date and time, in the time zone of the place shown.")
                        .font(.caption)
                        .foregroundStyle(Palette.gold)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("The clock keeps running on the chosen date.")
                        .font(.caption)
                        .foregroundStyle(Palette.gold)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button(action: backToNow) {
                    Label("Back to now", systemImage: "clock.arrow.circlepath")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(Palette.gold)
                .fixedSize()
            } else {
                Text("Changing the date keeps the clock running. Changing the time freezes it.")
                    .font(.caption)
                    .foregroundStyle(Palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func backToNow() {
        withAnimation(.easeInOut(duration: 0.3)) {
            timeExploration = nil
        }
    }

    private var presetMenu: some View {
        Menu {
            Section("Solstices & equinoxes") {
                ForEach(Season.allCases, id: \.self) { season in
                    Button { apply(season) } label: { Text(verbatim: label(of: season)) }
                }
            }
            Section("Equation of time") {
                ForEach(Array(EquationOfTimePoints.points(year: year).enumerated()), id: \.offset) { _, point in
                    Button { apply(point) } label: { Text(verbatim: label(of: point)) }
                }
            }
        } label: {
            Label("Preset", systemImage: "sparkles")
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .tint(Palette.gold)
        .fixedSize()
    }

    /// Un solstice ou un équinoxe est un instant précis : la date et l’heure sont fixées.
    private func apply(_ season: Season) {
        withAnimation(.easeInOut(duration: 0.3)) {
            timeExploration = .at(season.instant(year: year), in: timeZone)
        }
    }

    /// Un point de l’équation du temps est un jour : l’heure n’est pas touchée.
    private func apply(_ point: EotPoint) {
        guard let day = Self.parseDay(point.date) else { return }
        change { $0.settingDay(year: day.year, month: day.month, day: day.day) }
    }

    private static let separator = "\u{00A0}• "

    private static func joined(_ parts: [String?]) -> String {
        parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: separator)
    }

    private static func format(
        _ date: Date, dateStyle: DateFormatter.Style, timeStyle: DateFormatter.Style, in zone: TimeZone
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = zone
        formatter.dateStyle = dateStyle
        formatter.timeStyle = timeStyle
        return formatter.string(from: date)
    }

    private func label(of season: Season) -> String {
        let when = Self.format(season.instant(year: year), dateStyle: .medium, timeStyle: .short, in: timeZone)
        return Self.joined([String(localized: season.title), when])
    }

    private func label(of point: EotPoint) -> String {
        guard let day = Self.parseDay(point.date) else { return point.date }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? .now
        let text = Self.format(date, dateStyle: .medium, timeStyle: .none, in: .gmt)
        return Self.joined([text, String(localized: point.kind.title), Self.eotText(point.eotMinutes)])
    }

    private static func parseDay(_ iso: String) -> (year: Int, month: Int, day: Int)? {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        return parts.count == 3 ? (parts[0], parts[1], parts[2]) : nil
    }

    /// Équation du temps, par exemple « +16 min 27 s ».
    private static func eotText(_ minutes: Double) -> String {
        let total = Int((abs(minutes) * 60).rounded())
        let sign = minutes < 0 ? "−" : "+"
        return "\(sign)\(total / 60)\u{202F}min\u{00A0}\(String(format: "%02d", total % 60))\u{202F}s"
    }
}
