//
//  ClockSlotSubtitleTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

struct ClockSlotSubtitleTests {
    private let tokyo = PlaceRecord(name: "Tokyo", latitudeDeg: 35.6762, longitudeDeg: 139.6503,
                                    timeZoneIdentifier: "Asia/Tokyo")

    private func slot(named name: String?, place: PlaceRecord?) throws -> ClockSlot {
        var list = ClockSlotList.initial()
        _ = list.rename(id: "slot02", to: name)
        _ = list.setPlace(place, id: "slot02")
        return try #require(list.slot(id: "slot02"))
    }

    @Test func anUnnamedSlotFollowingHomeHasNoSubtitle() throws {
        #expect(try slot(named: nil, place: nil).managementSubtitle == nil)
    }

    @Test func aNamedSlotShowsItsTimeType() throws {
        let named = try slot(named: "Mon slot", place: nil)
        #expect(named.managementSubtitle == String(localized: named.timeType.defaultTitle))
    }

    @Test func anUnnamedSlotWithItsOwnPlaceShowsOnlyThePlace() throws {
        #expect(try slot(named: nil, place: tokyo).managementSubtitle == tokyo.label)
    }

    @Test func aNamedSlotWithItsOwnPlaceShowsTheTimeTypeThenThePlace() throws {
        let both = try slot(named: "Mon slot", place: tokyo)
        #expect(both.managementSubtitle == String(localized: both.timeType.defaultTitle) + " · " + tokyo.label)
    }
}
