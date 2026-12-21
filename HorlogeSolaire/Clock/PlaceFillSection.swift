//
//  PlaceFillSection.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI
import SolarCore
import CoreLocation

/// Remplit la zone de saisie : Greenwich (qui l’affiche aussi), position actuelle,
/// ville de la base, et recherche du nom et du fuseau d’après les coordonnées.
struct PlaceFillSection: View {
    @Binding var draft: PlaceDraft
    /// Appelé par « Greenwich », qui remplit la saisie et affiche aussitôt le lieu.
    let onGo: (PlaceRecord) -> Void
    @State private var showCities = false
    @State private var findResult: FindResult?
    @State private var isFinding = false
    @State private var isLocating = false
    @State private var suggestedName: String?
    /// Coordonnées pour lesquelles le résultat affiché a été produit.
    @State private var findAnchor = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsSectionTitle("Fill from")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    greenwichButton
                    locationButton
                    citiesButton
                    findButton
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        greenwichButton
                        locationButton
                        citiesButton
                    }
                    findButton
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        greenwichButton
                        locationButton
                    }
                    HStack(spacing: 8) {
                        citiesButton
                        findButton
                    }
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(Palette.gold)
            .lineLimit(1)
            if let findResult {
                Text(findResult.message)
                    .font(.caption)
                    .foregroundStyle(findResult.isWarning ? Color.orange.opacity(0.9) : Palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
                if let city = suggestedName {
                    Button("Use “\(city)” as name") {
                        draft.name = city
                        suggestedName = nil
                    }
                    .buttonStyle(.borderless)
                    .font(.footnote)
                    .foregroundStyle(Palette.gold)
                }
            }
        }
        .onChange(of: draft.coordinateKey) { _, _ in clearResultIfCoordinatesChanged() }
        .onChange(of: draft.name) { _, newValue in
            if newValue == suggestedName { suggestedName = nil }
        }
        .sheet(isPresented: $showCities) {
            CitySearchView { draft.fill($0) }
        }
    }

    // MARK: Boutons

    private var greenwichButton: some View {
        Button("Greenwich") {
            draft.fill(.greenwich)
            onGo(.greenwich)
        }
    }

    private var locationButton: some View {
        Button(action: useMyLocation) {
            Label("My location", systemImage: "location")
        }
        .disabled(isLocating)
    }

    private var citiesButton: some View {
        Button("Cities…") { showCities = true }
    }

    private var findButton: some View {
        Button(action: findNameAndTimeZone) {
            Label("Find name & time zone", systemImage: "magnifyingglass")
        }
        .disabled(draft.record?.latitudeDeg == nil || isFinding)
    }

    // MARK: Résultat

    /// Résultat de « Find name & time zone » et de « My location ».
    private enum FindResult {
        case found(city: String, km: Int)
        case far(city: String, km: Int)
        case located(city: String?, km: Int)
        case unavailable
        case locationDenied
        case locationFailed

        var isWarning: Bool {
            switch self {
            case .found, .located: false
            case .far, .unavailable, .locationDenied, .locationFailed: true
            }
        }

        var message: LocalizedStringKey {
            switch self {
            case let .found(city, km):
                "Nearest listed city: \(city), \(km) km away. Time zone set from it: check it near borders."
            case let .far(city, km):
                "Nearest listed city is \(city), \(km) km away. The time zone may be wrong."
            case let .located(city?, km):
                "Position set; time zone taken from this device. Nearest listed city: \(city), \(km) km."
            case .located:
                "Position set; time zone taken from this device."
            case .unavailable:
                "City data unavailable."
            case .locationDenied:
                "Location access is denied. Allow it in the system privacy settings."
            case .locationFailed:
                "Position unavailable. Try again."
            }
        }
    }

    private func clearResultIfCoordinatesChanged() {
        guard draft.coordinateKey != findAnchor else { return }
        findResult = nil
        suggestedName = nil
    }

    // MARK: Actions

    private func nearestCity(to latitude: Double, _ longitude: Double) async -> NearestCity? {
        await CityCatalog.load()?.nearest(latitudeDeg: latitude, longitudeDeg: longitude)
    }

    /// Reprend le nom de la ville si le nom est vide ; sinon le propose.
    private func adoptName(of city: City) {
        let current = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if current.isEmpty {
            draft.name = city.name
            suggestedName = nil
        } else {
            suggestedName = current == city.name ? nil : city.name
        }
    }

    /// Renseigne le fuseau d'après la ville de la base la plus proche, et le nom s'il est vide.
    private func findNameAndTimeZone() {
        guard let latitude = draft.record?.latitudeDeg, let longitude = draft.record?.longitudeDeg else { return }
        isFinding = true
        findAnchor = draft.coordinateKey
        Task {
            if let match = await nearestCity(to: latitude, longitude) {
                draft.timeZoneID = match.city.timeZoneIdentifier
                adoptName(of: match.city)
                let km = Int(match.distanceKm.rounded())
                findResult = km > 150 ? .far(city: match.city.name, km: km)
                                      : .found(city: match.city.name, km: km)
            } else {
                suggestedName = nil
                findResult = .unavailable
            }
            isFinding = false
        }
    }

    /// Position actuelle : coordonnées, fuseau de l'appareil, nom de la ville proche.
    private func useMyLocation() {
        isLocating = true
        suggestedName = nil
        findResult = nil
        Task {
            defer { isLocating = false }
            do {
                let location = try await LocationFetcher.current()
                let latitude = location.coordinate.latitude
                let longitude = location.coordinate.longitude
                draft.latitudeText = PlaceDraft.decimal(latitude)
                draft.longitudeText = PlaceDraft.decimal(longitude)
                findAnchor = draft.coordinateKey
                draft.timeZoneID = TimeZone.current.identifier
                if let match = await nearestCity(to: latitude, longitude) {
                    adoptName(of: match.city)
                    findResult = .located(city: match.city.name, km: Int(match.distanceKm.rounded()))
                } else {
                    findResult = .located(city: nil, km: 0)
                }
            } catch LocationFetcher.Failure.denied {
                findResult = .locationDenied
            } catch {
                findResult = .locationFailed
            }
        }
    }
}
