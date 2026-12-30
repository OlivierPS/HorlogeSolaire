//
//  ClockSlotListPlaceTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ClockSlotListPlaceTests {
    private let tokyo = PlaceRecord(name: "Tokyo", latitudeDeg: 35.6762, longitudeDeg: 139.6503,
                                    timeZoneIdentifier: "Asia/Tokyo")
    private let invalid = PlaceRecord(name: "Bad", latitudeDeg: 95, longitudeDeg: 0,
                                      timeZoneIdentifier: "Europe/Zurich")

    @Test func setPlaceGivesASlotItsOwnPlaceAndNilMakesItFollowHomeAgain() {
        var list = ClockSlotList.initial()
        let set = list.setPlace(tokyo, id: "slot02")
        #expect(set)
        #expect(list.slot(id: "slot02")?.place == tokyo)
        #expect(list.slot(id: "slot01")?.place == nil, "les autres slots ne changent pas")
        let cleared = list.setPlace(nil, id: "slot02")
        #expect(cleared)
        #expect(list.slot(id: "slot02")?.place == nil)
    }

    @Test func setPlaceRefusesAnInvalidPlaceAndAnUnknownIdentifier() {
        var list = ClockSlotList.initial()
        let before = list
        let refusedInvalid = list.setPlace(invalid, id: "slot01")
        let refusedUnknown = list.setPlace(tokyo, id: "nope")
        #expect(!refusedInvalid)
        #expect(!refusedUnknown)
        #expect(list == before)
    }

    @Test func setPlaceTrimsTheName() {
        var list = ClockSlotList.initial()
        let set = list.setPlace(PlaceRecord(name: "  Tokyo \n", latitudeDeg: 35.6762, longitudeDeg: 139.6503,
                                            timeZoneIdentifier: "Asia/Tokyo"), id: "slot03")
        #expect(set)
        #expect(list.slot(id: "slot03")?.place?.name == "Tokyo")
    }

    @Test func setPlaceKeepsTheRestOfTheSlot() {
        var list = ClockSlotList.initial()
        let renamed = list.rename(id: "slot04", to: "Mon légal")
        let deactivated = list.setActive(false, id: "slot04")
        let set = list.setPlace(tokyo, id: "slot04")
        #expect(renamed)
        #expect(deactivated)
        #expect(set)
        let slot = list.slot(id: "slot04")
        #expect(slot?.name == "Mon légal")
        #expect(slot?.isActive == false)
        #expect(slot?.timeType == .legal)
    }

    @Test func thePlaceSurvivesTheListJSON() throws {
        var list = ClockSlotList.initial()
        let set = list.setPlace(tokyo, id: "slot02")
        #expect(set)
        let decoded = try JSONDecoder().decode(ClockSlotList.self, from: JSONEncoder().encode(list))
        #expect(decoded == list)
        #expect(decoded.slot(id: "slot02")?.place == tokyo)
    }
}
