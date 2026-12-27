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
/// Les boutons de remplissage (Greenwich, My location, Cities…, Find nearby city) renseignent les champs
/// qu’ils connaissent en écrasant la saisie ; ceux qu’ils ont changés clignotent brièvement.
/// « Find nearby city » remplit les quatre champs comme si la ville avait été choisie dans « Cities… ».
/// « Find nearby city » et « Use device time zone » ne sont proposés que lorsque les coordonnées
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
    /// Coordonnées pour lesquelles le résultat affiché a été produit.
    @State private var findAnchor = ""
    /// Champs que le dernier bouton vient de changer (contour doré passager).
    @State private var flashed: Set<Field> = []

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Field: Hashable { case name, latitude, longitude, timeZone }

    /// Une ville est « proche » si elle est à moins de `maxCityDistanceKm` et si son temps solaire diffère
    /// de moins de `maxSolarMinutes` de celui de la position (4 minutes par degré de longitude).
    private static let maxCityDistanceKm = 150.0
    private static let maxSolarMinutes = 2.0

    private static func isNearby(_ match: NearestCity, longitude: Double) -> Bool {
        var delta = abs(match.city.placeRecord.longitudeDeg - longitude)
        if delta > 180 { delta = 360 - delta }
        return match.distanceKm <= maxCityDistanceKm && delta * 4 < maxSolarMinutes
    }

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

    /// La recherche d’une ville proche n’est proposée que si les coordonnées ont été changées à la main.
    private var showsFindButton: Bool {
        draft.coordinatesEditedByHand && working?.latitudeDeg != nil
    }

    /// Le fuseau de l’appareil n’est proposé que si les coordonnées ont été changées à la main
    /// et que le fuseau du popup n’a pas déjà la même heure légale que l’appareil.
    private var showsDeviceButton: Bool {
        draft.coordinatesEditedByHand && !Self.behavesLikeDevice(draft.timeZoneID)
    }

    /// Vrai si le fuseau a, maintenant et dans six mois, le même décalage UTC que celui de l’appareil
    /// (donc la même heure légale, été comme hiver) : Europe/Paris et Europe/Zurich, par exemple.
    private static func behavesLikeDevice(_ identifier: String) -> Bool {
        guard let zone = TimeZone(identifier: identifier) else { return false }
        let device = TimeZone.current
        let now = Date()
        let inSixMonths = now.addingTimeInterval(182 * 86_400)
        return [now, inSixMonths].allSatisfy {
            zone.secondsFromGMT(for: $0) == device.secondsFromGMT(for: $0)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsSectionTitle("Location entry")
            SettingsField("Name (optional)") {
                TextField("Bern", text: $draft.name)
                    .fieldStyle()
                    .filledFlash(flashed.contains(.name))
            }
            SettingsField("Latitude (optional)") {
                TextField("46.9 or 46°54′ N", text: $draft.latitudeText)
                    .fieldStyle()
                    .numericKeyboard()
                    .filledFlash(flashed.contains(.latitude))
            }
            if latitudeIsInvalid {
                SettingsErrorText("Invalid latitude (−90° to 90°).")
            }
            SettingsField("Longitude") {
                TextField("7.43 or 7°26′ E", text: $draft.longitudeText)
                    .fieldStyle()
                    .numericKeyboard()
                    .filledFlash(flashed.contains(.longitude))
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
            findMessage
            fillRow
            goButton
        }
        .padding(12)
        .background(Palette.ivory.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.rule, lineWidth: 1))
        .onChange(of: draft.coordinateKey) { _, _ in clearResultIfCoordinatesChanged() }
        .sheet(isPresented: $showCities) {
            CitySearchView { place in commit { $0.fill(place) } }
        }
    }

    // MARK: Fuseau

    private var zonePicker: some View {
        Picker("Time zone", selection: $draft.timeZoneID) {
            ForEach(zoneChoices, id: \.self) { Text($0).tag($0) }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .filledFlash(flashed.contains(.timeZone), outset: 4)
    }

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
            commit { $0.timeZoneID = TimeZone.current.identifier }
        } label: {
            Label(short ? "Device" : "Use device time zone", systemImage: "globe")
        }
        .accessibilityLabel("Use device time zone")
        .goldBordered()
        .fixedSize()
    }

    private var findButton: some View {
        Button(action: findNearbyCity) {
            Label("Find nearby city", systemImage: "magnifyingglass")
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
            commit { $0.fill(.greenwich) }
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

    /// Résultat de « Find nearby city » et de « My location ».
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
                "Filled from \(city), the nearest listed city, \(km) km away."
            case let .far(city, km):
                "The nearest listed city, \(city), is \(km) km away: too far to be used."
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
    private var findMessage: some View {
        if let findResult {
            Text(findResult.message)
                .font(.caption)
                .foregroundStyle(findResult.isWarning ? Color.orange.opacity(0.9) : Palette.textDim)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func clearResultIfCoordinatesChanged() {
        guard draft.coordinateKey != findAnchor else { return }
        findResult = nil
    }

    // MARK: Modifications faites par les boutons

    /// Applique une modification de la zone de saisie par un bouton, et fait clignoter les champs changés.
    private func commit(_ mutate: (inout PlaceDraft) -> Void) {
        var updated = draft
        mutate(&updated)
        var changed = Set<Field>()
        if updated.name != draft.name { changed.insert(.name) }
        if updated.latitudeText != draft.latitudeText { changed.insert(.latitude) }
        if updated.longitudeText != draft.longitudeText { changed.insert(.longitude) }
        if updated.timeZoneID != draft.timeZoneID { changed.insert(.timeZone) }
        draft = updated
        flash(changed)
    }

    private func flash(_ fields: Set<Field>) {
        guard !fields.isEmpty else { return }
        flashed.formUnion(fields)
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            if reduceMotion {
                flashed.subtract(fields)
            } else {
                withAnimation(.easeOut(duration: 0.5)) { flashed.subtract(fields) }
            }
        }
    }

    // MARK: Actions

    private func nearestCity(to latitude: Double, _ longitude: Double) async -> NearestCity? {
        await CityCatalog.load()?.nearest(latitudeDeg: latitude, longitudeDeg: longitude)
    }

    /// Remplit les quatre champs avec la ville de la base la plus proche, comme si elle avait été choisie
    /// dans « Cities… », si elle est « proche » (voir `isNearby`). Sinon les champs ne changent pas.
    /// Une fois la ville reprise, le bouton disparaît (les coordonnées comptent comme remplies).
    private func findNearbyCity() {
        guard let latitude = working?.latitudeDeg, let longitude = working?.longitudeDeg else { return }
        isFinding = true
        findAnchor = draft.coordinateKey
        Task {
            defer { isFinding = false }
            guard let match = await nearestCity(to: latitude, longitude) else {
                findResult = .unavailable
                return
            }
            let km = Int(match.distanceKm.rounded())
            guard Self.isNearby(match, longitude: longitude) else {
                findResult = .far(city: match.city.name, km: km)
                return
            }
            commit { $0.fill(match.city.placeRecord) }
            findAnchor = draft.coordinateKey
            findResult = .found(city: match.city.name, km: km)
        }
    }

    /// Position actuelle : renseigne les quatre champs d’après la position, en écrasant la saisie :
    /// fuseau de l’appareil, et nom de la ville proche à moins de `maxCityDistanceKm`.
    /// Sans ville assez proche, le nom reste vide.
    private func useMyLocation() {
        isLocating = true
        findResult = nil
        Task {
            defer { isLocating = false }
            do {
                let location = try await LocationFetcher.current()
                let latitude = location.coordinate.latitude
                let longitude = location.coordinate.longitude
                let match = await nearestCity(to: latitude, longitude)
                let nearCity = match.flatMap { Self.isNearby($0, longitude: longitude) ? $0.city : nil }
                commit { updated in
                    updated.latitudeText = PlaceDraft.decimal(latitude)
                    updated.longitudeText = PlaceDraft.decimal(longitude)
                    updated.timeZoneID = TimeZone.current.identifier
                    updated.name = nearCity?.name ?? ""
                    updated.markCoordinatesFilled()
                }
                findAnchor = draft.coordinateKey
                findResult = .located(city: match?.city.name, km: Int((match?.distanceKm ?? 0).rounded()))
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

    /// Contour doré passager autour d’un champ que vient de changer un bouton. `outset` l’écarte du champ.
    func filledFlash(_ on: Bool, outset: CGFloat = 0) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Palette.gold, lineWidth: 2)
                .padding(-outset)
                .opacity(on ? 1 : 0)
                .allowsHitTesting(false)
        }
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
