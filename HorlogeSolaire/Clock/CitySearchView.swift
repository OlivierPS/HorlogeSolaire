//
//  CitySearchView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Recherche d'une ville dans la base GeoNames. Choisir une ville remplit le lieu de travail.
struct CitySearchView: View {
    let onSelect: (PlaceRecord) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var index: CityIndex?
    @State private var loadFailed = false
    @State private var query = ""
    @FocusState private var searchFocused: Bool
    /// Taille du nom de la ville : elle suit « Larger Text » (iOS, iPadOS) ; fixe sur Mac.
    @ScaledMetric(relativeTo: .subheadline) private var cityNameSize = 16

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var results: [City] {
        trimmedQuery.count >= 2 ? (index?.search(trimmedQuery) ?? []) : []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cities").panelTitle()
                Spacer()
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            TextField("Search a city", text: $query)
                .fieldStyle()
                .focused($searchFocused)
                .onSubmit {
                    if let first = results.first { choose(first) }
                }
            content
            Text("City data: [GeoNames](https://www.geonames.org), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Filtered and reformatted for this app.")
                .font(.caption)
                .foregroundStyle(Palette.textFaint)
                .tint(Palette.textDim)
                .fixedSize(horizontal: false, vertical: true)
            .font(.caption)
            .foregroundStyle(Palette.textFaint)
        }
        .padding(16)
        .frame(minWidth: 340, idealWidth: 400, minHeight: 440)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
        .task {
            index = await CityCatalog.load()
            loadFailed = index == nil
        }
        .onAppear { searchFocused = true }
    }

    @ViewBuilder
    private var content: some View {
        if loadFailed {
            note("City data unavailable.")
        } else if index == nil {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if trimmedQuery.count < 2 {
            note("Type at least 2 letters.")
        } else if results.isEmpty {
            note("No city found.")
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(results) { city in
                        Button { choose(city) } label: {
                            row(city)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().overlay(Palette.rule)
                    }
                }
            }
        }
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(Palette.textDim)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func row(_ city: City) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(city.name)
                .font(.system(size: cityNameSize))
                .foregroundStyle(Palette.ivory)
            Text("\(country(city)) · \(city.timeZoneIdentifier) · \(offsetText(city.timeZoneIdentifier))")
                .font(.caption)
                .foregroundStyle(Palette.textDim)
        }
        .padding(.vertical, 7)
    }

    private func country(_ city: City) -> String {
        Locale.current.localizedString(forRegionCode: city.countryCode) ?? city.countryCode
    }

    /// Décalage UTC actuel du fuseau (tient compte de l'heure d'été en cours).
    private func offsetText(_ identifier: String) -> String {
        guard let zone = TimeZone(identifier: identifier) else { return "" }
        let seconds = zone.secondsFromGMT()
        let sign = seconds < 0 ? "−" : "+"
        let hours = abs(seconds) / 3600
        let minutes = abs(seconds) % 3600 / 60
        return minutes == 0 ? "UTC\(sign)\(hours)" : String(format: "UTC%@%d:%02d", sign, hours, minutes)
    }

    private func choose(_ city: City) {
        onSelect(city.placeRecord)
        dismiss()
    }
}

#Preview {
    CitySearchView { _ in }
}
