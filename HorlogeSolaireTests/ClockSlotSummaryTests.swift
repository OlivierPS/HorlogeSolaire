//
//  ClockSlotSummaryTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

struct ClockSlotSummaryTests {
    private func slot(named name: String?) throws -> ClockSlot {
        var list = ClockSlotList.initial()
        _ = list.rename(id: "slot02", to: name)
        return try #require(list.slot(id: "slot02"))
    }

    @Test func anUnnamedSlotShowsThePlaceThenTheTimeTypeOnce() throws {
        let slot = try slot(named: nil)
        #expect(slot.summaryParts(placeName: "Lausanne") == ["Lausanne", String(localized: slot.timeType.defaultTitle)])
    }

    @Test func aNamedSlotShowsItsNameThePlaceThenTheTimeType() throws {
        let slot = try slot(named: "Mon slot")
        #expect(slot.summaryParts(placeName: "Tokyo")
                == ["Mon slot", "Tokyo", String(localized: slot.timeType.defaultTitle)])
    }

    @Test func aPlaceWithoutNameIsOmitted() throws {
        let slot = try slot(named: "Mon slot")
        #expect(slot.summaryParts(placeName: "") == ["Mon slot", String(localized: slot.timeType.defaultTitle)])
    }

    @Test func theSpokenSummaryUsesCommas() throws {
        let slot = try slot(named: "Mon slot")
        #expect(slot.spokenSummary(placeName: "Tokyo")
                == "Mon slot, Tokyo, " + String(localized: slot.timeType.defaultTitle))
    }
}
