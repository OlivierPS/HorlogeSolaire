//
//  PlaceEntryZone.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 22.12.2026.
//


import SwiftUI
import SolarCore
import CoreLocation

/// Ce que fait le bouton d’action de la zone de saisie.
enum PlaceEntryAction {
    /// « Go » affiche le lieu sur l’horloge, sans rien enregistrer (Explore > Place).
    case go
    /// « Save » fixe le lieu de référence (Settings > Home location).
    case save

    var title: LocalizedStringKey {
        switch self {
        case .go: "Go"
        case .save: "Save"
        }
    }

    var symbol: String {
        switch self {
        case .go: "binoculars"
        case .save: "checkmark"
        }
    }
}

/// Une seconde action de la zone, à côté du bouton d’action : « Add to places » (Explore). Elle mémorise la saisie
/// sans rien afficher. `refusal` dit pourquoi la saisie ne peut pas l’être (nil si elle le peut).
struct PlaceEntryAdd {
    let refusal: (PlaceRecord) -> PlaceList.AddRefusal?
    let perform: (PlaceRecord) -> Void
}

/// La zone de saisie : nom, latitude, longitude, fuseau, les sources pour la remplir et le bouton d’action
/// (« Go » ou « Save », selon `action`).
/// Les boutons de remplissage (Greenwich, My location, Cities…) renseignent les champs qu’ils connaissent
/// en écrasant la saisie ; ceux qu’ils ont changés clignotent brièvement.
/// « Find nearby city » et « Use device time zone » ne sont proposés que lorsque les coordonnées
/// ont été modifiées à la main depuis le dernier remplissage.
///
/// « Find nearby city » et « My location » cherchent la ville la plus proche et gardent les coordonnées.
/// À `NearestCity.exactDistanceKm` ou moins, la ville tient lieu du lieu : son nom (et, pour « Find nearby
/// city », son fuseau) est repris sans rien demander. Au-delà, le message donne la distance et l’écart de
/// temps solaire, et l’utilisateur choisit : la ville entière, son nom entre parenthèses (ce n’est pas
/// le nom exact du lieu), ou son fuseau.
struct PlaceEntryZone: View {
    @Binding var draft: PlaceDraft
    /// Lieu de comparaison : le lieu affiché sur l’horloge (`.go`) ou le lieu de référence enregistré
    /// (`.save`). Le bouton d’action est grisé quand la saisie est identique.
    let shown: PlaceRecord
    /// Appelé par le bouton d’action avec la saisie valide.
    let onGo: (PlaceRecord) -> Void
    var action: PlaceEntryAction = .go
    /// « My location » : proposé seulement dans Settings > Home location, le seul endroit où l’app demande la
    /// position de l’appareil. Explore (`false`) n’y a pas accès : Home y est un bouton de destination.
    var offersMyLocation = true
    /// « Add to places », à côté du bouton d’action (nil dans Settings > Home location).
    var add: PlaceEntryAdd?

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
            actionRow
        }
        .submitLabel(.done)
        .onSubmit { hideKeyboard() }
        .onChange(of: isFinding) { _, finding in if finding { hideKeyboard() } }
        .onChange(of: isLocating) { _, locating in if locating { hideKeyboard() } }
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

    // MARK: Sources et bouton d’action

    private var fillRow: some View {
        SettingsField("Fill from") {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { greenwichButton; sourceButton; citiesButton }
                HStack(spacing: 8) { greenwichButton; sourceButton; citiesButton }
                    .labelStyle(.titleOnly)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) { greenwichButton; sourceButton }
                    citiesButton
                }
            }
            .goldBordered()
            .lineLimit(1)
        }
    }

    /// Remplit avec Greenwich, sans rien afficher : seul le bouton d’action agit sur l’horloge.
    private var greenwichButton: some View {
        Button("Greenwich") {
            commit { $0.fill(.greenwich) }
        }
    }

    private var locationButton: some View {
        Button(action: useMyLocation) {
            Label("My location", systemImage: "location")
        }
        .disabled(isLocating)
    }

    /// « My location » seulement là où la zone le propose (Settings > Home location).
    @ViewBuilder
    private var sourceButton: some View {
        if offersMyLocation {
            locationButton
        }
    }

    private var citiesButton: some View {
        Button("Cities…") { showCities = true }
    }

    /// « Go » reporte la saisie sur l’horloge ; « Save » l’enregistre comme lieu de référence.
    /// Grisé si la saisie est invalide ou identique à `shown`.
    private var actionButton: some View {
        Button {
            if let working {
                hideKeyboard()
                onGo(working)
            }
        } label: {
            Label(action.title, systemImage: action.symbol)
                .frame(maxWidth: .infinity)
        }
        .goldBordered()
        .disabled(working == nil || working == shown)
    }

    /// Pourquoi la saisie ne peut pas être ajoutée aux lieux (nil si elle le peut, ou s’il n’y a pas de saisie valide).
    private var addRefusal: PlaceList.AddRefusal? {
        guard let add, let working else { return nil }
        return add.refusal(working)
    }

    private var addRefusalText: LocalizedStringKey? {
        guard let addRefusal else { return nil }
        switch addRefusal {
        case .missingName: return "Give the place a name to add it."
        case .isHome: return "This place is already your Home place."
        case .alreadyPresent: return "This place is already in your list."
        case .listFull: return "The list is full."
        case .invalidPlace: return nil
        }
    }

    /// « Add to places » mémorise la saisie sans rien afficher. Grisé si elle est invalide ou refusée.
    private func addButton(_ add: PlaceEntryAdd) -> some View {
        Button {
            if let working {
                hideKeyboard()
                add.perform(working)
            }
        } label: {
            Label("Add to places", systemImage: "plus")
                .frame(maxWidth: .infinity)
        }
        .goldBordered()
        .disabled(working == nil || addRefusal != nil)
    }

    /// Le bouton d’action seul, ou côte à côte avec « Add to places » (puis l’un sous l’autre si la place manque),
    /// suivi de la raison d’un refus.
    @ViewBuilder
    private var actionRow: some View {
        if let add {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { actionButton; addButton(add) }
                HStack(spacing: 8) { actionButton; addButton(add) }
                    .labelStyle(.titleOnly)
                VStack(spacing: 8) { actionButton; addButton(add) }
            }
            if let addRefusalText {
                resultText(addRefusalText, warning: false)
            }
        } else {
            actionButton
        }
    }

    // MARK: Résultat

    /// La ville la plus proche des coordonnées, quand elle est à plus de `NearestCity.exactDistanceKm` :
    /// de quoi informer l’utilisateur et lui laisser le choix.
    private struct CityOffer {
        let city: City
        let km: Double
        let solarMinutes: Double

        init(match: NearestCity, longitude: Double) {
            city = match.city
            km = match.distanceKm
            solarMinutes = match.solarMinutesDifference(longitudeDeg: longitude)
        }

        /// Le nom entre parenthèses : ce n’est pas le nom exact du lieu.
        var parenthesizedName: String { "(\(city.name))" }

        var message: LocalizedStringKey {
            let distance = formattedDistance(km)
            let minutes = Int(solarMinutes.rounded())
            if minutes == 0 {
                return "The nearest listed city, \(city.name), is \(distance) away; its solar time is nearly the same."
            }
            return "The nearest listed city, \(city.name), is \(distance) away; its solar time differs by \(minutes) min."
        }
    }

    /// Résultat de « Find nearby city » et de « My location ».
    private enum FindResult {
        /// « Find nearby city », ville à 5 km ou moins : nom et fuseau repris.
        case found(city: String, km: Double)
        /// « My location » : `city` est la ville dont le nom a été repris (à 5 km ou moins), nil sinon.
        case located(city: String?, km: Double)
        /// Ville à plus de 5 km : l’utilisateur choisit. `fromDevice` : l’offre suit « My location ».
        case offer(CityOffer, fromDevice: Bool)
        case unavailable
        case locationDenied
        case locationFailed

        var isWarning: Bool {
            switch self {
            case .found, .located, .offer: false
            case .unavailable, .locationDenied, .locationFailed: true
            }
        }

        var message: LocalizedStringKey {
            switch self {
            case let .found(city, km):
                "Name and time zone taken from \(city), the nearest listed city, \(formattedDistance(km)) away."
            case let .located(city?, km):
                "Position set; time zone taken from this device. Name taken from \(city), \(formattedDistance(km)) away."
            case .located:
                "Position set; time zone taken from this device."
            case let .offer(offer, _):
                offer.message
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
            VStack(alignment: .leading, spacing: 8) {
                if case .offer(_, fromDevice: true) = findResult {
                    resultText("Position set; time zone taken from this device.", warning: false)
                }
                resultText(findResult.message, warning: findResult.isWarning)
                if case let .offer(offer, _) = findResult {
                    offerButtons(offer)
                }
            }
        }
    }

    private func resultText(_ key: LocalizedStringKey, warning: Bool) -> some View {
        Text(key)
            .font(.caption)
            .foregroundStyle(warning ? Color.orange.opacity(0.9) : Palette.textDim)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func offerButtons(_ offer: CityOffer) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { cityButton(offer); nameButton(offer); zoneButton(offer) }
            VStack(alignment: .leading, spacing: 8) { cityButton(offer); nameButton(offer); zoneButton(offer) }
        }
        .goldBordered()
        .lineLimit(1)
    }

    /// La ville entière, comme si elle avait été choisie dans « Cities… ».
    private func cityButton(_ offer: CityOffer) -> some View {
        Button {
            commit { $0.fill(offer.city.placeRecord) }
            findAnchor = draft.coordinateKey
            findResult = nil
        } label: {
            Label("Use this city", systemImage: "building.2")
        }
    }

    private func nameButton(_ offer: CityOffer) -> some View {
        Button {
            commit { $0.name = offer.parenthesizedName }
        } label: {
            Label("Use its name", systemImage: "tag")
        }
        .disabled(draft.name == offer.parenthesizedName)
    }

    private func zoneButton(_ offer: CityOffer) -> some View {
        Button {
            commit { $0.timeZoneID = offer.city.timeZoneIdentifier }
        } label: {
            Label("Use its time zone", systemImage: "globe")
        }
        .disabled(draft.timeZoneID == offer.city.timeZoneIdentifier)
    }

    private func clearResultIfCoordinatesChanged() {
        guard draft.coordinateKey != findAnchor else { return }
        findResult = nil
    }

    // MARK: Modifications faites par les boutons

    /// Applique une modification de la zone de saisie par un bouton, et fait clignoter les champs changés.
    private func commit(_ mutate: (inout PlaceDraft) -> Void) {
        hideKeyboard()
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

    /// Cherche la ville la plus proche des coordonnées saisies, qui restent telles quelles. À
    /// `NearestCity.exactDistanceKm` ou moins, le nom et le fuseau de la ville sont repris ; au-delà,
    /// l’utilisateur est informé de la distance et de l’écart de temps solaire, et choisit.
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
            if match.isExact {
                commit { updated in
                    updated.name = match.city.name
                    updated.timeZoneID = match.city.timeZoneIdentifier
                }
                findResult = .found(city: match.city.name, km: match.distanceKm)
            } else {
                findResult = .offer(CityOffer(match: match, longitude: longitude), fromDevice: false)
            }
        }
    }

    /// Position actuelle : renseigne les quatre champs d’après la position, en écrasant la saisie :
    /// fuseau de l’appareil, et nom de la ville la plus proche si elle est à `NearestCity.exactDistanceKm`
    /// ou moins (sinon le nom reste vide et l’utilisateur choisit, comme pour « Find nearby city »).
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
                let exactCity = match.flatMap { $0.isExact ? $0.city : nil }
                commit { updated in
                    updated.latitudeText = PlaceDraft.decimal(latitude)
                    updated.longitudeText = PlaceDraft.decimal(longitude)
                    updated.timeZoneID = TimeZone.current.identifier
                    updated.name = exactCity?.name ?? ""
                    updated.markCoordinatesFilled()
                }
                findAnchor = draft.coordinateKey
                if let match {
                    findResult = match.isExact
                        ? .located(city: match.city.name, km: match.distanceKm)
                        : .offer(CityOffer(match: match, longitude: longitude), fromDevice: true)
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

/// Distance dans l’unité de la langue de l’utilisateur (km ou miles) : sans décimale, sauf sous 10 km.
private func formattedDistance(_ km: Double) -> String {
    let digits: FloatingPointFormatStyle<Double> = km < 10
        ? .number.precision(.fractionLength(0...1))
        : .number.precision(.fractionLength(0))
    return Measurement(value: km, unit: UnitLength.kilometers)
        .formatted(.measurement(width: .abbreviated, usage: .road, numberFormatStyle: digits))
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
