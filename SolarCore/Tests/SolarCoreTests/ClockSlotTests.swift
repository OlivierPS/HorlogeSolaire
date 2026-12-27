//
//  ClockSlotTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ClockSlotTests {

    @Test func historicalIdentifiersAreFixed() {
        #expect(ClockSlot.historicalID(for: .trueSolar) == "trueSolar00")
        #expect(ClockSlot.historicalID(for: .meanSolar) == "meanSolar00")
        #expect(ClockSlot.historicalID(for: .latin) == "latin00")
        #expect(ClockSlot.historicalID(for: .legal) == "legal00")
    }

    @Test func onlyHistoricalIdentifiersMapBackToATimeType() {
        for type in TimeType.allCases {
            #expect(ClockSlot.historicalTimeType(forID: ClockSlot.historicalID(for: type)) == type)
        }
        #expect(ClockSlot.historicalTimeType(forID: "slot01") == nil)
        #expect(ClockSlot.historicalTimeType(forID: "latin01") == nil)
    }

    @Test func historicalSlotHasTheCurrentDrawingAndNoNameOrPlace() {
        let slot = ClockSlot.historical(.latin)
        #expect(slot.id == "latin00")
        #expect(slot.timeType == .latin)
        #expect(slot.isActive)
        #expect(slot.name == nil)
        #expect(slot.place == nil)
        #expect(slot.designID == "classic00")
        #expect(slot.handsID == nil)
        #expect(slot.variantID == "default")
    }

    @Test func generatedIdentifiersAreOpaqueAndOrdered() {
        #expect(ClockSlot.generatedID(serial: 1) == "slot01")
        #expect(ClockSlot.generatedID(serial: 9) == "slot09")
        #expect(ClockSlot.generatedID(serial: 10) == "slot10")
        #expect(ClockSlot.generatedID(serial: 123) == "slot123")
        #expect(ClockSlot.serial(inID: "slot07") == 7)
        #expect(ClockSlot.serial(inID: "slot123") == 123)
        #expect(ClockSlot.serial(inID: "latin00") == nil)
        #expect(ClockSlot.serial(inID: "slot") == nil)
    }

    @Test func nameIsTrimmedAndEmptyMeansDefault() {
        #expect(ClockSlot.normalizedName("  Soir  ") == "Soir")
        #expect(ClockSlot.normalizedName("   ") == nil)
        #expect(ClockSlot.normalizedName("") == nil)
        #expect(ClockSlot.normalizedName(nil) == nil)
        #expect(ClockSlot(id: "slot01", name: "  x ", timeType: .legal).name == "x")
    }

    @Test func duplicateKeepsEverythingButTheIdentifier() {
        let original = ClockSlot(id: "slot03", name: "Montre", timeType: .meanSolar, isActive: false,
                                 designID: "d1", handsID: "h1", variantID: "v1", place: .greenwich)
        let copy = original.duplicated(id: "slot04")
        #expect(copy.id == "slot04")
        #expect(copy.isActive, "une copie est active")
        #expect(copy.name == "Montre")
        #expect(copy.timeType == .meanSolar)
        #expect(copy.designID == "d1" && copy.handsID == "h1" && copy.variantID == "v1")
        #expect(copy.place == .greenwich)
    }

    @Test func roundTripKeepsAllFields() throws {
        let slot = ClockSlot(id: "slot02", name: "Greenwich", timeType: .latin, isActive: false,
                             designID: "d2", handsID: "h2", variantID: "v2", place: .greenwich)
        let data = try JSONEncoder().encode(slot)
        #expect(try JSONDecoder().decode(ClockSlot.self, from: data) == slot)
    }

    @Test func missingOptionalFieldsTakeTheirDefaults() throws {
        let json = #"{"id":"slot05","timeType":"latin"}"#
        let slot = try JSONDecoder().decode(ClockSlot.self, from: Data(json.utf8))
        #expect(slot.id == "slot05")
        #expect(slot.timeType == .latin)
        #expect(slot.isActive)
        #expect(slot.name == nil && slot.handsID == nil && slot.place == nil)
        #expect(slot.designID == "classic00" && slot.variantID == "default")
    }

    @Test func unknownTimeTypeOrEmptyIdentifierIsRejected() {
        let unknown = #"{"id":"slot05","timeType":"martian"}"#
        let empty = #"{"id":"","timeType":"latin"}"#
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(ClockSlot.self, from: Data(unknown.utf8))
        }
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(ClockSlot.self, from: Data(empty.utf8))
        }
    }
}
