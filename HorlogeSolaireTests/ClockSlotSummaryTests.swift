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
        let summary = slot.summary(placeName: "Lausanne")
        #expect(summary.parts() == ["Lausanne", String(localized: slot.timeType.shortTitle)])
    }

    @Test func aNamedSlotShowsItsNameThePlaceThenTheTimeType() throws {
        let slot = try slot(named: "Mon slot")
        let summary = slot.summary(placeName: "Tokyo")
        #expect(summary.parts() == ["Mon slot", "Tokyo", String(localized: slot.timeType.shortTitle)])
    }

    @Test func thePlaceIsTheFirstThingToGoWhenTheLineIsShortened() throws {
        let slot = try slot(named: "Mon slot")
        let summary = slot.summary(placeName: "Tokyo")
        #expect(summary.parts(withPlace: false) == ["Mon slot", String(localized: slot.timeType.shortTitle)])
        #expect(summary.parts(withPlace: false).last == String(localized: slot.timeType.shortTitle),
                "le type d’heure reste toujours")
    }

    @Test func aPlaceWithoutNameIsOmitted() throws {
        let slot = try slot(named: "Mon slot")
        let summary = slot.summary(placeName: "")
        #expect(summary.place == nil)
        #expect(summary.parts() == ["Mon slot", String(localized: slot.timeType.shortTitle)])
    }

    @Test func aCompactLineAtHomeWithoutNameKeepsOnlyTheShortTimeType() throws {
        let slot = try slot(named: nil)
        let summary = slot.summary(placeName: "Lausanne", isHome: true)
        #expect(summary.compactParts() == [String(localized: slot.timeType.shortTitle)])
    }

    @Test func aCompactLineElsewhereWithoutNameKeepsThePlaceAndTheShortTimeType() throws {
        let slot = try slot(named: nil)
        let summary = slot.summary(placeName: "Tokyo", isHome: false)
        #expect(summary.compactParts() == ["Tokyo", String(localized: slot.timeType.shortTitle)])
    }

    @Test func aCompactLineWithANameKeepsOnlyTheName() throws {
        let slot = try slot(named: "Mon slot")
        let summary = slot.summary(placeName: "Tokyo", isHome: false)
        #expect(summary.compactParts() == ["Mon slot"])
    }

    @Test func theSpokenSummaryUsesCommasAndKeepsThePlace() throws {
        let slot = try slot(named: "Mon slot")
        #expect(slot.spokenSummary(placeName: "Tokyo")
                == "Mon slot, Tokyo, " + String(localized: slot.timeType.defaultTitle))
    }
}
