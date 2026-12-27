//
//  PlaceMemorySlotsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct PlaceMemorySlotsTests {
    private func record(_ name: String, longitude: Double) -> PlaceRecord {
        PlaceRecord(name: name, latitudeDeg: 51.47722, longitudeDeg: longitude,
                    timeZoneIdentifier: "Europe/London")
    }

    @Test func thereAreFiveSlotsInOrder() {
        #expect(PlaceRegister.allCases == [.main, .second, .third, .fourth, .fifth])
    }

    @Test func fourthAndFifthCanBeSavedAndCleared() {
        var memory = PlaceMemory(main: record("Main", longitude: 0))
        let savedFourth = memory.save(record("Four", longitude: 0.3), in: .fourth)
        let savedFifth = memory.save(record("Five", longitude: 0.4), in: .fifth)
        #expect(savedFourth)
        #expect(savedFifth)
        #expect(memory[.fourth]?.name == "Four")
        #expect(memory[.fifth]?.name == "Five")
        let clearedFourth = memory.clear(.fourth)
        #expect(clearedFourth)
        #expect(memory[.fourth] == nil)
        #expect(memory[.fifth]?.name == "Five")
    }

    @Test func mainStillCannotBeCleared() {
        var memory = PlaceMemory(main: record("Main", longitude: 0))
        let cleared = memory.clear(.main)
        #expect(cleared == false)
        #expect(memory.main.name == "Main")
    }

    @Test func emptySlotsAreOmittedFromJSON() throws {
        let memory = PlaceMemory(main: record("Main", longitude: 0),
                                 second: record("Two", longitude: 0.1),
                                 third: record("Three", longitude: 0.2))
        let data = try JSONEncoder().encode(memory)
        let text = String(decoding: data, as: UTF8.self)
        #expect(!text.contains("fourth"))
        #expect(!text.contains("fifth"))
    }

    @Test func threeSlotDataStillDecodes() throws {
        let old = PlaceMemory(main: record("Main", longitude: 0),
                              second: record("Two", longitude: 0.1),
                              third: record("Three", longitude: 0.2))
        let data = try JSONEncoder().encode(old)
        let decoded = try JSONDecoder().decode(PlaceMemory.self, from: data)
        #expect(decoded == old)
        #expect(decoded[.fourth] == nil)
        #expect(decoded[.fifth] == nil)
    }

    @Test func fiveSlotRoundTrip() throws {
        var memory = PlaceMemory(main: record("Main", longitude: 0))
        for (slot, lon) in [(PlaceRegister.second, 0.1), (.third, 0.2), (.fourth, 0.3), (.fifth, 0.4)] {
            memory.save(record(slot.rawValue, longitude: lon), in: slot)
        }
        let data = try JSONEncoder().encode(memory)
        let decoded = try JSONDecoder().decode(PlaceMemory.self, from: data)
        #expect(decoded == memory)
    }
}
