//
//  NearestCityTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct NearestCityTests {
    private let cities = [
        City(id: 1, name: "Paris", countryCode: "FR", latitudeDeg: 48.8534, longitudeDeg: 2.3488,
             timeZoneIdentifier: "Europe/Paris", population: 2_138_551),
        City(id: 3, name: "Genève", countryCode: "CH", latitudeDeg: 46.2022, longitudeDeg: 6.1457,
             timeZoneIdentifier: "Europe/Zurich", population: 183_981),
        City(id: 4, name: "Zürich", countryCode: "CH", latitudeDeg: 47.3667, longitudeDeg: 8.55,
             timeZoneIdentifier: "Europe/Zurich", population: 341_730),
        City(id: 5, name: "London", countryCode: "GB", latitudeDeg: 51.5085, longitudeDeg: -0.1257,
             timeZoneIdentifier: "Europe/London", population: 8_961_989),
        City(id: 6, name: "Londrina", countryCode: "BR", latitudeDeg: -23.31, longitudeDeg: -51.1628,
             timeZoneIdentifier: "America/Sao_Paulo", population: 569_733)
    ]

    @Test func distanceBetweenParisAndLondon() {
        let km = GeoDistance.kilometers(fromLatitudeDeg: 48.8534, longitudeDeg: 2.3488,
                                        toLatitudeDeg: 51.5085, longitudeDeg: -0.1257)
        #expect(abs(km - 344) < 3)
    }

    @Test func distanceToSamePointIsZero() {
        let km = GeoDistance.kilometers(fromLatitudeDeg: 51.47722, longitudeDeg: 0,
                                        toLatitudeDeg: 51.47722, longitudeDeg: 0)
        #expect(km == 0)
    }

    @Test func distanceCrossesTheAntimeridian() {
        let km = GeoDistance.kilometers(fromLatitudeDeg: 0, longitudeDeg: 179.9,
                                        toLatitudeDeg: 0, longitudeDeg: -179.9)
        #expect(abs(km - 22.2) < 1)
    }

    @Test func nearestPicksTheClosestCityNotTheMostPopulated() {
        let index = CityIndex(cities: cities)
        let zurich = index.nearest(latitudeDeg: 47.4, longitudeDeg: 8.5)
        #expect(zurich?.city.name == "Zürich")
        #expect((zurich?.distanceKm ?? 999) < 10)
        #expect(index.nearest(latitudeDeg: -23.0, longitudeDeg: -51.0)?.city.name == "Londrina")
    }

    @Test func nearestAcrossHemispheres() {
        let index = CityIndex(cities: cities)
        #expect(index.nearest(latitudeDeg: 46.0, longitudeDeg: 6.0)?.city.name == "Genève")
        #expect(index.nearest(latitudeDeg: 51.0, longitudeDeg: 0.0)?.city.name == "London")
    }

    @Test func nearestOnEmptyIndexIsNil() {
        #expect(CityIndex(cities: []).nearest(latitudeDeg: 0, longitudeDeg: 0) == nil)
    }
}
