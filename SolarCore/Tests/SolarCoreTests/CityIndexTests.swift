//
//  CityIndexTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct CityIndexTests {
    private let cities = [
        City(id: 1, name: "Paris", countryCode: "FR", latitudeDeg: 48.8534, longitudeDeg: 2.3488,
             timeZoneIdentifier: "Europe/Paris", population: 2_138_551, alternateNames: ["Parigi"]),
        City(id: 2, name: "Paris", countryCode: "US", latitudeDeg: 33.6609, longitudeDeg: -95.5555,
             timeZoneIdentifier: "America/Chicago", population: 24_171),
        City(id: 3, name: "Genève", countryCode: "CH", latitudeDeg: 46.2022, longitudeDeg: 6.1457,
             timeZoneIdentifier: "Europe/Zurich", population: 183_981, alternateNames: ["Geneva", "Genf"]),
        City(id: 4, name: "Zürich", countryCode: "CH", latitudeDeg: 47.3667, longitudeDeg: 8.55,
             timeZoneIdentifier: "Europe/Zurich", population: 341_730, alternateNames: ["Zurich"]),
        City(id: 5, name: "London", countryCode: "GB", latitudeDeg: 51.5085, longitudeDeg: -0.1257,
             timeZoneIdentifier: "Europe/London", population: 8_961_989, alternateNames: ["Londres"]),
        City(id: 6, name: "Londrina", countryCode: "BR", latitudeDeg: -23.31, longitudeDeg: -51.1628,
             timeZoneIdentifier: "America/Sao_Paulo", population: 569_733),
        City(id: 7, name: "Saint-Étienne", countryCode: "FR", latitudeDeg: 45.4339, longitudeDeg: 4.3903,
             timeZoneIdentifier: "Europe/Paris", population: 171_483)
    ]

    private var index: CityIndex { CityIndex(cities: cities) }

    @Test func searchIgnoresAccentsCaseAndHyphens() {
        #expect(index.search("geneve").map(\.id) == [3])
        #expect(index.search("GENÈVE").map(\.id) == [3])
        #expect(index.search("saint etienne").map(\.id) == [7])
        #expect(index.search("Saint-Étienne").map(\.id) == [7])
    }

    @Test func exactMatchesComeFirstThenMostPopulated() {
        #expect(index.search("paris").map(\.id) == [1, 2])
    }

    @Test func alternateNamesAreSearchable() {
        #expect(index.search("londres").map(\.id) == [5])
        #expect(index.search("zurich").map(\.id) == [4])
    }

    @Test func prefixBeforeContainsAndPopulationOrder() {
        #expect(index.search("lond").map(\.id) == [5, 6])
        #expect(index.search("ondon").map(\.id) == [5])
    }

    @Test func emptyQueryAndLimit() {
        #expect(index.search("").isEmpty)
        #expect(index.search("   ").isEmpty)
        #expect(index.search("a", limit: 2).count == 2)
        #expect(index.count == 7)
    }

    @Test func cityBecomesValidPlaceRecord() {
        let record = cities[2].placeRecord
        #expect(record.isValid)
        #expect(record.name == "Genève")
        #expect(record.timeZoneIdentifier == "Europe/Zurich")
    }

    @Test func compactJSONDecodes() throws {
        let json = """
        [{"i":1,"n":"X","c":"CH","la":46.5,"lo":6.6,"tz":"Europe/Zurich","p":100,"a":["Y"]},
         {"i":2,"n":"Z","c":"FR","la":48.0,"lo":2.0,"tz":"Europe/Paris","p":50}]
        """
        let decoded = try JSONDecoder().decode([City].self, from: Data(json.utf8))
        #expect(decoded.count == 2)
        #expect(decoded[0].alternateNames == ["Y"])
        #expect(decoded[1].alternateNames.isEmpty)
        #expect(decoded[1].timeZoneIdentifier == "Europe/Paris")
    }
}
