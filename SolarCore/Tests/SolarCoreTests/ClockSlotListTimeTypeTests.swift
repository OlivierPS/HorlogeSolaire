//
//  ClockSlotListTimeTypeTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

/// Changer le type d’heure d’un slot : seul le type change.
@Suite struct ClockSlotListTimeTypeTests {

    @Test func setTimeTypeChangesOnlyTheType() throws {
        var list = ClockSlotList.initial()
        let renamed = list.rename(id: "slot03", to: "Soir")
        let deactivated = list.setActive(false, id: "slot03")
        #expect(renamed && deactivated)
        let before = try #require(list.slot(id: "slot03"))
        let orderBefore = list.slots.map { $0.id }
        let serialBefore = list.nextSerial

        let changed = list.setTimeType(.legal, id: "slot03")
        #expect(changed)

        let after = try #require(list.slot(id: "slot03"))
        var expected = before
        expected.timeType = .legal
        #expect(after == expected, "nom, activité, design, aiguilles, variante et lieu sont conservés")
        #expect(list.slots.map { $0.id } == orderBefore, "l’ordre ne change pas")
        #expect(list.nextSerial == serialBefore, "le compteur d’identifiants ne bouge pas")
    }

    @Test func settingTheSameTypeIsAllowed() {
        var list = ClockSlotList.initial()
        let changed = list.setTimeType(.latin, id: "slot03")
        #expect(changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func goingBackAndForthRestoresTheSlot() throws {
        var list = ClockSlotList.initial()
        let before = try #require(list.slot(id: "slot02"))
        let there = list.setTimeType(.latin, id: "slot02")
        let back = list.setTimeType(before.timeType, id: "slot02")
        #expect(there && back)
        #expect(list.slot(id: "slot02") == before)
    }

    @Test func unknownIdentifiersAreRefused() {
        var list = ClockSlotList.initial()
        let changed = list.setTimeType(.legal, id: "nope")
        #expect(!changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func theNewTypeSurvivesTheJSONRoundTrip() throws {
        var list = ClockSlotList.initial()
        let changed = list.setTimeType(.meanSolar, id: "slot04")
        #expect(changed)
        let data = try JSONEncoder().encode(list)
        let decoded = try JSONDecoder().decode(ClockSlotList.self, from: data)
        #expect(decoded.slot(id: "slot04")?.timeType == .meanSolar)
    }
}
