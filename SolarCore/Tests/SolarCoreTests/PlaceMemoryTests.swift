//
//  PlaceMemoryTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct PlaceMemoryTests {
    private let bern = PlaceRecord(name: "Bern", latitudeDeg: 46.948, longitudeDeg: 7.4474,
                                   timeZoneIdentifier: "Europe/Zurich")
    private let sydney = PlaceRecord(name: "Sydney", latitudeDeg: -33.8688, longitudeDeg: 151.2093,
                                     timeZoneIdentifier: "Australia/Sydney")
    private let oslo = PlaceRecord(name: "Oslo", latitudeDeg: 59.9139, longitudeDeg: 10.7522,
                                   timeZoneIdentifier: "Europe/Oslo")

    private func names(_ memory: PlaceMemory) -> [String] { memory.places.places.map { $0.name } }

    // MARK: - Home location

    @Test func aNewMemoryHasOnlyItsHome() {
        let memory = PlaceMemory(main: bern)
        #expect(memory.main == bern)
        #expect(memory.places.isEmpty)
    }

    @Test func setHomeReplacesTheHomeAndRefusesAnInvalidPlace() {
        var memory = PlaceMemory(main: bern)
        let changed = memory.setHome(sydney)
        #expect(changed)
        #expect(memory.main == sydney)
        let invalid = PlaceRecord(name: "Bad", latitudeDeg: 95, longitudeDeg: 0, timeZoneIdentifier: "Europe/Zurich")
        let refused = memory.setHome(invalid)
        #expect(!refused)
        #expect(memory.main == sydney)
    }

    @Test func setHomeTrimsTheName() {
        var memory = PlaceMemory(main: bern)
        let changed = memory.setHome(PlaceRecord(name: "  Oslo \n", latitudeDeg: 59.9139, longitudeDeg: 10.7522,
                                                 timeZoneIdentifier: "Europe/Oslo"))
        #expect(changed)
        #expect(memory.main.name == "Oslo")
    }

    // MARK: - Lieux mémorisés

    @Test func placesAreAddedRemovedMovedAndRenamed() {
        var memory = PlaceMemory(main: bern)
        let addedSydney = memory.add(sydney)
        let addedOslo = memory.add(oslo)
        #expect(addedSydney?.id == "place01")
        #expect(addedOslo?.id == "place02")
        #expect(names(memory) == ["Sydney", "Oslo"])
        let moved = memory.move(id: "place02", to: 0)
        #expect(moved)
        #expect(names(memory) == ["Oslo", "Sydney"])
        let renamed = memory.rename(id: "place01", to: "Sidney")
        #expect(renamed)
        #expect(names(memory) == ["Oslo", "Sidney"])
        let removed = memory.remove(id: "place02")
        #expect(removed)
        #expect(names(memory) == ["Sidney"])
        #expect(memory.main == bern, "la Home location ne change pas")
    }

    @Test func theHomeCannotBeAddedAsAPlace() {
        var memory = PlaceMemory(main: bern)
        let nearHome = PlaceRecord(name: "Chez moi", latitudeDeg: 46.9484, longitudeDeg: 7.4474,
                                   timeZoneIdentifier: "Europe/Zurich")
        #expect(memory.refusal(adding: bern) == .alreadyPresent)
        #expect(memory.refusal(adding: nearHome) == .alreadyPresent, "44 m, nom différent")
        let added = memory.add(nearHome)
        #expect(added == nil)
        #expect(memory.places.isEmpty)
    }

    @Test func otherRefusalsComeFromTheList() {
        var memory = PlaceMemory(main: bern)
        let unnamedHome = PlaceRecord(name: nil, latitudeDeg: 46.948, longitudeDeg: 7.4474,
                                      timeZoneIdentifier: "Europe/Zurich")
        let invalid = PlaceRecord(name: "Bad", latitudeDeg: 95, longitudeDeg: 0, timeZoneIdentifier: "Europe/Zurich")
        #expect(memory.refusal(adding: invalid) == .invalidPlace)
        #expect(memory.refusal(adding: unnamedHome) == .missingName, "le nom manque avant le doublon")
        #expect(memory.refusal(adding: sydney) == nil)
        memory.add(sydney)
        #expect(memory.refusal(adding: sydney) == .alreadyPresent)
        for index in 1..<PlaceList.maxCount {
            memory.add(PlaceRecord(name: "Lieu \(index)", latitudeDeg: 10 + Double(index), longitudeDeg: 0,
                                   timeZoneIdentifier: "Europe/London"))
        }
        #expect(memory.places.count == PlaceList.maxCount)
        #expect(memory.refusal(adding: oslo) == .listFull)
    }

    // MARK: - JSON

    @Test func roundTripKeepsTheHomeAndThePlacesAndWritesTheSchemaNumber() throws {
        var memory = PlaceMemory(main: bern)
        memory.add(sydney)
        memory.add(oslo)
        let data = try JSONEncoder().encode(memory)
        let decoded = try JSONDecoder().decode(PlaceMemory.self, from: data)
        #expect(decoded == memory)
        let raw = try JSONSerialization.jsonObject(with: data)
        let object = try #require(raw as? [String: Any])
        #expect(object["schema"] as? Int == PlaceMemory.schemaVersion)
        #expect(object["main"] != nil)
    }

    @Test func anOldFiveRegisterFileStillGivesItsHome() throws {
        let json = #"""
        {"main":{"name":"Bern","latitudeDeg":46.948,"longitudeDeg":7.4474,"timeZoneIdentifier":"Europe/Zurich"},
         "second":{"name":"Sydney","latitudeDeg":-33.8688,"longitudeDeg":151.2093,"timeZoneIdentifier":"Australia/Sydney"}}
        """#
        let memory = try JSONDecoder().decode(PlaceMemory.self, from: Data(json.utf8))
        #expect(memory.main == bern)
        #expect(memory.places.isEmpty, "les anciennes mémoires ne sont pas reprises")
    }

    @Test func aMissingOrInvalidHomeFailsToDecode() {
        let missing = #"{"places":{}}"#
        let invalid = #"{"main":{"name":"Bad","latitudeDeg":95,"longitudeDeg":0,"timeZoneIdentifier":"Europe/Zurich"}}"#
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(PlaceMemory.self, from: Data(missing.utf8))
        }
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(PlaceMemory.self, from: Data(invalid.utf8))
        }
    }
}
