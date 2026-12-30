//
//  ClockSlotPlaceTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ClockSlotPlaceTests {
    private let bern = PlaceRecord(name: "Bern", latitudeDeg: 46.948, longitudeDeg: 7.4474,
                                   timeZoneIdentifier: "Europe/Zurich")
    private let tokyo = PlaceRecord(name: "Tokyo", latitudeDeg: 35.6762, longitudeDeg: 139.6503,
                                    timeZoneIdentifier: "Asia/Tokyo")
    private let oslo = PlaceRecord(name: "Oslo", latitudeDeg: 59.9139, longitudeDeg: 10.7522,
                                   timeZoneIdentifier: "Europe/Oslo")

    @Test func aSlotWithoutPlaceFollowsHome() {
        let slot = ClockSlot(id: "slot01", timeType: .legal)
        #expect(slot.place == nil)
        #expect(slot.resolvedPlace(home: bern) == bern)
        #expect(slot.resolvedPlace(home: oslo) == oslo, "il suit un changement de Home")
    }

    @Test func aSlotWithItsOwnPlaceKeepsIt() {
        let slot = ClockSlot(id: "slot02", timeType: .trueSolar, place: tokyo)
        #expect(slot.resolvedPlace(home: bern) == tokyo)
        #expect(slot.resolvedPlace(home: oslo) == tokyo, "il ne suit pas Home")
    }

    @Test func theOwnPlaceSurvivesJSON() throws {
        let slot = ClockSlot(id: "slot03", timeType: .latin, place: tokyo)
        let decoded = try JSONDecoder().decode(ClockSlot.self, from: JSONEncoder().encode(slot))
        #expect(decoded == slot)
        #expect(decoded.resolvedPlace(home: bern) == tokyo)
    }

    @Test func aSlotWithoutPlaceWritesNoPlaceKey() throws {
        let slot = ClockSlot(id: "slot04", timeType: .legal)
        let raw = try JSONSerialization.jsonObject(with: JSONEncoder().encode(slot))
        let object = try #require(raw as? [String: Any])
        #expect(object["place"] == nil, "nil veut dire « suit Home » : rien n’est écrit")
    }

    @Test func duplicatingASlotCopiesItsPlace() throws {
        var list = ClockSlotList.initial()
        let added = list.add(timeType: .legal, place: tokyo)
        let original = try #require(added)
        let duplicated = list.duplicate(id: original.id)
        let copy = try #require(duplicated)
        #expect(copy.place == tokyo)
        #expect(copy.resolvedPlace(home: bern) == tokyo)
    }
}
