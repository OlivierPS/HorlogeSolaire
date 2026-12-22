//
//  PlaceEntryZone.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 22.12.2026.
//


import SwiftUI
import SolarCore
import CoreLocation

/// La zone de saisie : nom, latitude, longitude, fuseau, les sources pour la remplir et le bouton « Go ».
/// « Find name & time zone » et « Use device time zone » n’apparaissent que lorsque les coordonnées
/// ont été modifiées à la main depuis le dernier remplissage.
struct PlaceEntryZone: View {
    @Binding var draft: PlaceDraft
    /// Lieu actuellement affiché sur l’horloge : « Go » est grisé quand la saisie est déjà affichée.
    let shown: PlaceRecord
    /// Affiche un lieu sur l’horloge (« Go », et « Greenwich » qui remplit puis affiche).
    let onGo: (PlaceRecord) -> Void

    @State private var showCities = false
    @State private var findResult: FindResult?
    @State private var isFinding = false
    @State private var isLocating = false
    @State private var suggestedName: String?
    /// Coordonnées pour lesquelles le résultat affiché a été produit.
    @State private var findAnchor = ""

    private static let zoneIDs = TimeZone.knownTimeZoneIdentifiers.sorted()

    private var zoneChoices: [String] {
        Self.zoneIDs.contains(draft.timeZoneID) || draft.timeZoneID.isEmpty
            ? Self.zoneIDs : [draft.timeZoneID] + Self.zoneIDs
    }

    private var working: PlaceRecord? { draft.record }

    private var latitudeIsBlank: Bool {
        draft.latitudeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var latitudeIsInvalid: Bool {
        !latitudeIsBlank && CoordinateParser.parse(draft.latitudeText, axis: .latitude) == nil
    }

    private var longitudeIsInvalid: Bool {
        CoordinateParser.parse(draft.longitudeText, axis: .longitude) == nil
    }

    /// Le fuseau de l’appareil n’est proposé que si les coordonnées ont été changées à la main
    /// et que le fuseau choisi n’est pas déjà celui de l’appareil.
    private var showsDeviceButton: Bool {
        draft.coordinatesEditedByHand && draft.timeZoneID != TimeZone.current.identifier
    }

    /// La recherche du nom et du fuseau n’est proposée que si les coordonnées ont été changées à la main.
    private var showsFindButton: Bool {
        draft.coordinatesEditedByHand && working?.latitudeDeg != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsSectionTitle("Location entry")
            SettingsField("Name (optional)") {
                TextField("Bern", text: $draft.name)
                    .fieldStyle()
            }
            SettingsField("Latitude (optional)") {
                TextField("46.9 or 46°54′ N", text: $draft.latitudeText)
                    .fieldStyle()
                    .numericKeyboard()
            }
            if latitudeIsInvalid {
                SettingsErrorText("Invalid latitude (−90° to 90°).")
            }
            SettingsField("Longitude") {
                TextField("7.43 or 7°26′ E", text: $draft.longitudeText)
                    .fieldStyle()
                    .numericKeyboard()
            }
            if longitudeIsInvalid {
                SettingsErrorText("Invalid longitude (−180° to 180°).")
            }
            if let record = working {
                Text(record.coordinatesText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Palette.textDim)
            }
            SettingsField("Time zone") { zoneRow }
            if showsFindButton { findButton }
            findMessages
            fillRow
            goButton
        }
        .padding(12)
        .background(Palette.ivory.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.rule, lineWidth: 1))
        .onChange(of: draft.coordinateKey) { _, _ in clearResultIfCoordinatesChanged() }
        .onChange(of: draft.name) { _, newValue in
            if newValue == suggestedName { suggestedName = nil }
        }
        .sheet(isPresented: $showCities) {
            CitySearchView { draft.fill($0) }
        }
    }

    // MARK: Fuseau

    private var zonePicker: some View {
        Picker("Time zone", selection: $draft.timeZoneID) {
            ForEach(zoneChoices, id: \.self) { Text($0).tag($0) }
        }
        .labelsHidden()
        .pickerStyle(.menu)
    }

    /// Le sélecteur de fuseau ; à sa droite, « Use device time zone » quand il est proposé.
    /// Le sélecteur de fuseau ; juste à sa droite, « Use device time zone » quand il est proposé.
    @ViewBuilder
    private var zoneRow: some View {
        if showsDeviceButton {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { zonePicker; deviceButton(short: false); Spacer(minLength: 0) }
                HStack(spacing: 8) { zonePicker; deviceButton(short: true); Spacer(minLength: 0) }
                VStack(alignment: .leading, spacing: 8) { zonePicker; deviceButton(short: false) }
            }
        } else {
            HStack { zonePicker; Spacer(minLength: 0) }
        }
    }

    private func deviceButton(short: Bool) -> some View {
        Button {
            draft.timeZoneID = TimeZone.current.identifier
        } label: {
            Label(short ? "Device" : "Use device time zone", systemImage: "globe")
        }
        .accessibilityLabel("Use device time zone")
        .goldBordered()
        .fixedSize()
    }

    private var findButton: some View {
        Button(action: findNameAndTimeZone) {
            Label("Find name & time zone", systemImage: "magnifyingglass")
        }
        .disabled(isFinding)
        .goldBordered()
        .lineLimit(1)
    }

    // MARK: Sources et « Go »

    private var fillRow: some View {
        SettingsField("Fill from") {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { greenwichButton; locationButton; citiesButton }
                HStack(spacing: 8) { greenwichButton; locationButton; citiesButton }
                    .labelStyle(.titleOnly)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) { greenwichButton; locationButton }
                    citiesButton
                }
            }
            .goldBordered()
            .lineLimit(1)
        }
    }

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

    /// Reporte la saisie sur l’horloge. Grisé si la saisie est invalide ou déjà affichée.
    private var goButton: some View {
        Button {
            if let working { onGo(working) }
        } label: {
            Label("Go", systemImage: "binoculars")
                .frame(maxWidth: .infinity)
        }
        .goldBordered()
        .disabled(working == nil || working == shown)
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

    @ViewBuilder
    private var findMessages: some View {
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

    /// Renseigne le fuseau d’après la ville de la base la plus proche, et le nom s’il est vide.
    private func findNameAndTimeZone() {
        guard let latitude = working?.latitudeDeg, let longitude = working?.longitudeDeg else { return }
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

    /// Position actuelle : coordonnées, fuseau de l’appareil, nom de la ville proche.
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
                draft.timeZoneID = TimeZone.current.identifier
                draft.markCoordinatesFilled()
                findAnchor = draft.coordinateKey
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

private extension View {
    /// Style des boutons d’action de la zone de saisie, identique à celui des autres panneaux.
    func goldBordered() -> some View {
        self
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(Palette.gold)
    }
}

#Preview {
    @Previewable @State var draft = PlaceDraft()
    PlaceEntryZone(draft: $draft, shown: PlaceStore.defaultPlace, onGo: { _ in })
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
