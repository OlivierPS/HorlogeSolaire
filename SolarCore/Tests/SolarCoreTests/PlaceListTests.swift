//
//  PlaceListTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct PlaceListTests {

    private func ids(_ list: PlaceList) -> [String] { list.places.map { $0.id } }
    private func names(_ list: PlaceList) -> [String] { list.places.map { $0.name } }

    private func record(_ name: String?, latitude: Double? = 46.5, longitude: Double = 6.6,
                        timeZone: String = "Europe/Zurich") -> PlaceRecord {
        PlaceRecord(name: name, latitudeDeg: latitude, longitudeDeg: longitude, timeZoneIdentifier: timeZone)
    }

    /// Des lieux à plus de 100 km les uns des autres : jamais pris pour le même.
    private func distinct(_ index: Int) -> PlaceRecord {
        record("Lieu \(index)", latitude: 10 + Double(index), longitude: 0, timeZone: "Europe/London")
    }

    private func filled(_ count: Int) -> PlaceList {
        var list = PlaceList()
        for index in 0..<count {
            list.add(distinct(index + 1))
        }
        return list
    }

    private func saved(_ serial: Int) throws -> SavedPlace {
        try #require(SavedPlace(id: PlaceList.generatedID(serial: serial), place: distinct(serial)))
    }

    // MARK: - SavedPlace

    @Test func aSavedPlaceNeedsAnIdentifierAValidPlaceAndAName() {
        #expect(SavedPlace(id: "place01", place: record("Oslo")) != nil)
        #expect(SavedPlace(id: "", place: record("Oslo")) == nil, "identifiant vide")
        #expect(SavedPlace(id: "place01", place: record(nil)) == nil, "sans nom")
        #expect(SavedPlace(id: "place01", place: record("   ")) == nil, "nom vide")
        #expect(SavedPlace(id: "place01", place: record("Oslo", longitude: 200)) == nil, "longitude invalide")
        #expect(SavedPlace(id: "place01", place: record("Oslo", timeZone: "Mars/Olympus")) == nil, "fuseau inconnu")
    }

    @Test func aSavedPlaceTrimsItsName() {
        #expect(SavedPlace(id: "place01", place: record("  Oslo "))?.name == "Oslo")
    }

    @Test func renamedKeepsTheIdentifierAndRefusesABlankName() throws {
        let oslo = try #require(SavedPlace(id: "place01", place: record("Oslo")))
        let renamed = try #require(oslo.renamed(to: " Bergen "))
        #expect(renamed.id == "place01")
        #expect(renamed.name == "Bergen")
        #expect(renamed.place.longitudeDeg == oslo.place.longitudeDeg)
        #expect(oslo.renamed(to: "  ") == nil)
        #expect(oslo.renamed(to: nil) == nil)
    }

    // MARK: - Construction

    @Test func aNewListIsEmpty() {
        let list = PlaceList()
        #expect(list.isEmpty)
        #expect(list.count == 0)
        #expect(list.canAdd)
        #expect(list.nextSerial == 1)
    }

    @Test func invalidListsAreRefused() throws {
        let first = try saved(1)
        #expect(PlaceList(places: [first, first]) == nil, "identifiants uniques")
        let many = try (1...(PlaceList.maxCount + 1)).map { try saved($0) }
        #expect(PlaceList(places: many) == nil, "plafond")
        #expect(PlaceList(places: Array(many.prefix(PlaceList.maxCount))) != nil)
        #expect(PlaceList(places: []) != nil, "une liste vide est permise")
    }

    @Test func counterStartsAboveExistingSerials() throws {
        let list = try #require(PlaceList(places: [try saved(4), try saved(7)], nextSerial: 1))
        #expect(list.nextSerial == 8)
    }

    // MARK: - Ajout

    @Test func addAppendsAPlaceWithAnOpaqueIdentifier() throws {
        var list = PlaceList()
        let result = list.add(record("  Lausanne "))
        let added = try #require(result)
        #expect(added.id == "place01")
        #expect(added.name == "Lausanne")
        #expect(list.places == [added])
        let second = list.add(distinct(2))
        #expect(second?.id == "place02")
        #expect(names(list) == ["Lausanne", "Lieu 2"])
    }

    @Test func addRefusesAnInvalidOrUnnamedPlace() {
        var list = PlaceList()
        #expect(list.refusal(adding: record("Nulle part", latitude: 95)) == .invalidPlace)
        #expect(list.refusal(adding: record(nil)) == .missingName)
        #expect(list.refusal(adding: record("   ")) == .missingName)
        let invalid = list.add(record("Nulle part", longitude: 200))
        let unnamed = list.add(record(nil))
        #expect(invalid == nil)
        #expect(unnamed == nil)
        #expect(list.isEmpty)
        #expect(list.nextSerial == 1, "un refus ne consomme pas d’identifiant")
    }

    @Test func addRefusesAPlaceThatIsAlreadyThere() {
        var list = PlaceList()
        list.add(record("Lausanne", latitude: 46.5, longitude: 6.6))
        #expect(list.refusal(adding: record("Autre nom", latitude: 46.5004, longitude: 6.6)) == .alreadyPresent,
                "44 m, nom différent")
        let duplicate = list.add(record("Autre nom", latitude: 46.5004, longitude: 6.6))
        #expect(duplicate == nil)
        #expect(list.count == 1)
        #expect(list.refusal(adding: record("Autre nom", latitude: 46.5020, longitude: 6.6)) == nil, "222 m")
    }

    @Test func aFullListRefusesNewPlaces() {
        var list = filled(PlaceList.maxCount)
        #expect(list.count == PlaceList.maxCount)
        #expect(!list.canAdd)
        #expect(list.refusal(adding: distinct(50)) == .listFull)
        let extra = list.add(distinct(50))
        #expect(extra == nil)
        #expect(list.count == PlaceList.maxCount)
        #expect(Set(ids(list)).count == PlaceList.maxCount)
    }

    @Test func aDuplicateIsReportedBeforeAFullList() {
        let list = filled(PlaceList.maxCount)
        #expect(list.refusal(adding: distinct(3)) == .alreadyPresent)
    }

    @Test func identifiersAreNeverReused() throws {
        var list = PlaceList()
        let firstResult = list.add(distinct(1))
        let first = try #require(firstResult)
        let removed = list.remove(id: first.id)
        #expect(removed)
        let secondResult = list.add(distinct(2))
        let second = try #require(secondResult)
        #expect(first.id == "place01")
        #expect(second.id == "place02")
    }

    // MARK: - Lecture d’un lieu

    @Test func entryByIdentifier() {
        let list = filled(3)
        #expect(list.entry(id: "place02")?.name == "Lieu 2")
        #expect(list.entry(id: "nope") == nil)
        #expect(list.index(of: "place03") == 2)
    }

    @Test func entryMatchingIgnoresTheNameAndUsesTheTolerance() {
        var list = PlaceList()
        list.add(record("Lausanne", latitude: 46.5, longitude: 6.6))
        #expect(list.entry(matching: record("Chez moi", latitude: 46.5004, longitude: 6.6))?.name == "Lausanne")
        #expect(list.entry(matching: record(nil, latitude: 46.5004, longitude: 6.6)) != nil)
        #expect(list.entry(matching: record("Lausanne", latitude: 46.52, longitude: 6.6)) == nil, "2,2 km")
        #expect(list.entry(matching: record("Lausanne", timeZone: "Europe/Paris")) == nil, "autre fuseau")
    }

    // MARK: - Suppression

    @Test func removeTakesOutAPlace() {
        var list = filled(3)
        let removed = list.remove(id: "place02")
        #expect(removed)
        #expect(ids(list) == ["place01", "place03"])
        let unknown = list.remove(id: "nope")
        #expect(!unknown)
        #expect(list.count == 2)
    }

    @Test func removeAllowsAnEmptyList() {
        var list = filled(1)
        let removed = list.remove(id: "place01")
        #expect(removed)
        #expect(list.isEmpty)
    }

    // MARK: - Ordre d’affichage

    private func makeList(named names: [String]) -> PlaceList {
        var list = PlaceList()
        for (index, name) in names.enumerated() {
            list.add(record(name, latitude: 10 + Double(index), longitude: 0, timeZone: "Europe/London"))
        }
        return list
    }

    private func sortedNames(_ list: PlaceList, locale: String = "en_US") -> [String] {
        list.sortedPlaces(locale: Locale(identifier: locale)).map { $0.name }
    }

    private func sortedIDs(_ list: PlaceList) -> [String] {
        list.sortedPlaces(locale: Locale(identifier: "en_US")).map { $0.id }
    }

    @Test func sortedPlacesAreAlphabeticalIgnoringCaseAndAccents() {
        let list = makeList(named: ["Sydney", "bern", "Zürich", "Éze", "Oslo", "Zagreb"])
        let expected = ["bern", "Éze", "Oslo", "Sydney", "Zagreb", "Zürich"]
        #expect(sortedNames(list) == expected)
        #expect(sortedNames(list, locale: "fr_CH") == expected)
    }

    @Test func sortedPlacesCompareNumbersAsNumbers() {
        let list = makeList(named: ["Lieu 10", "Lieu 2", "Lieu 1"])
        #expect(sortedNames(list) == ["Lieu 1", "Lieu 2", "Lieu 10"])
    }

    @Test func sortedPlacesKeepTheAdditionOrderForEqualNames() {
        let list = makeList(named: ["Zed", "oslo", "Oslo", "OSLO"])
        #expect(sortedIDs(list) == ["place02", "place03", "place04", "place01"])
    }

    @Test func sortingDoesNotChangeTheStoredOrderAndFollowsRenames() {
        var list = makeList(named: ["Zurich", "Bern", "Oslo"])
        #expect(sortedIDs(list) == ["place02", "place03", "place01"])
        #expect(ids(list) == ["place01", "place02", "place03"], "l’ordre enregistré ne change pas")
        let renamed = list.rename(id: "place02", to: "Zagreb")
        #expect(renamed)
        #expect(sortedIDs(list) == ["place03", "place02", "place01"])
    }

    @Test func sortingAnEmptyListGivesAnEmptyArray() {
        #expect(PlaceList().sortedPlaces().isEmpty)
    }

    // MARK: - Nom

    @Test func renameChangesTheNameAndKeepsThePlace() {
        var list = filled(2)
        let renamed = list.rename(id: "place01", to: "  Maison ")
        #expect(renamed)
        #expect(names(list) == ["Maison", "Lieu 2"])
        #expect(list.entry(id: "place01")?.place.latitudeDeg == 11)
    }

    @Test func renameRefusesABlankNameAndAnUnknownIdentifier() {
        var list = filled(2)
        let blank = list.rename(id: "place01", to: "   ")
        let missing = list.rename(id: "place01", to: nil)
        let unknown = list.rename(id: "nope", to: "x")
        #expect(!blank)
        #expect(!missing)
        #expect(!unknown)
        #expect(names(list) == ["Lieu 1", "Lieu 2"])
    }

    // MARK: - JSON

    @Test func roundTripKeepsTheListAndWritesTheSchemaNumber() throws {
        var list = filled(3)
        let removed = list.remove(id: "place02")
        #expect(removed)
        let data = try JSONEncoder().encode(list)
        let decoded = try JSONDecoder().decode(PlaceList.self, from: data)
        #expect(decoded == list)
        #expect(decoded.nextSerial == 4)
        let raw = try JSONSerialization.jsonObject(with: data)
        let object = try #require(raw as? [String: Any])
        #expect(object["schema"] as? Int == PlaceList.schemaVersion)
    }

    @Test func decodingSkipsUnreadableAndDuplicateEntries() throws {
        let json = #"""
        {"schema":1,"nextSerial":3,"places":[
          {"id":"place03","place":{"name":"Oslo","latitudeDeg":59.9,"longitudeDeg":10.7,"timeZoneIdentifier":"Europe/Oslo"}},
          {"id":"place01","place":{"name":"Nulle part","latitudeDeg":95,"longitudeDeg":0,"timeZoneIdentifier":"Europe/Oslo"}},
          {"id":"place02","place":{"latitudeDeg":1,"longitudeDeg":1,"timeZoneIdentifier":"Europe/Oslo"}},
          {"id":"","place":{"name":"Sans identifiant","latitudeDeg":1,"longitudeDeg":1,"timeZoneIdentifier":"Europe/Oslo"}},
          {"id":"place03","place":{"name":"Bergen","latitudeDeg":60.4,"longitudeDeg":5.3,"timeZoneIdentifier":"Europe/Oslo"}},
          {"id":"place04","place":{"name":"Stockholm","latitudeDeg":59.3,"longitudeDeg":18.1,"timeZoneIdentifier":"Europe/Stockholm"}}]}
        """#
        let list = try JSONDecoder().decode(PlaceList.self, from: Data(json.utf8))
        #expect(ids(list) == ["place03", "place04"])
        #expect(list.entry(id: "place03")?.name == "Oslo", "le premier des doublons l’emporte")
        #expect(list.nextSerial == 5)
    }

    @Test func decodingRestoresTheInvariants() throws {
        let empty = try JSONDecoder().decode(PlaceList.self, from: Data(#"{"places":[]}"#.utf8))
        #expect(empty == PlaceList())
        let missing = try JSONDecoder().decode(PlaceList.self, from: Data("{}".utf8))
        #expect(missing == PlaceList())

        let many = (1...(PlaceList.maxCount + 5))
            .map { #"{"id":"place\#($0)","place":{"name":"L\#($0)","latitudeDeg":\#($0),"longitudeDeg":0,"timeZoneIdentifier":"Europe/London"}}"# }
            .joined(separator: ",")
        let capped = try JSONDecoder().decode(PlaceList.self, from: Data(#"{"places":[\#(many)]}"#.utf8))
        #expect(capped.count == PlaceList.maxCount)
        #expect(capped.nextSerial == PlaceList.maxCount + 1)
    }

    @Test func decodingRaisesTheCounterAboveExistingIdentifiers() throws {
        let json = #"{"nextSerial":1,"places":[{"id":"place09","place":{"name":"Oslo","latitudeDeg":59.9,"longitudeDeg":10.7,"timeZoneIdentifier":"Europe/Oslo"}}]}"#
        var list = try JSONDecoder().decode(PlaceList.self, from: Data(json.utf8))
        #expect(list.nextSerial == 10)
        let added = list.add(distinct(1))
        #expect(added?.id == "place10")
    }

    @Test func nonObjectJSONFailsToDecode() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(PlaceList.self, from: Data("[1,2]".utf8))
        }
    }
}
