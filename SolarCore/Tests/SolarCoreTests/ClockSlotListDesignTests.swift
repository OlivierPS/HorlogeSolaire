//
//  ClockSlotListDesignTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

/// Changer le design d’un slot : seul le design change.
@Suite struct ClockSlotListDesignTests {

    @Test func setDesignChangesOnlyTheDesign() throws {
        var list = ClockSlotList.initial()
        let renamed = list.rename(id: "slot03", to: "Soir")
        let deactivated = list.setActive(false, id: "slot03")
        #expect(renamed && deactivated)
        let before = try #require(list.slot(id: "slot03"))
        let orderBefore = list.slots.map { $0.id }
        let serialBefore = list.nextSerial

        let changed = list.setDesign("classic01", id: "slot03")
        #expect(changed)

        let after = try #require(list.slot(id: "slot03"))
        var expected = before
        expected.designID = "classic01"
        #expect(after == expected, "nom, activité, type d’heure, aiguilles, variante et lieu sont conservés")
        #expect(list.slots.map { $0.id } == orderBefore, "l’ordre ne change pas")
        #expect(list.nextSerial == serialBefore, "le compteur d’identifiants ne bouge pas")
    }

    @Test func settingTheSameDesignIsAllowed() {
        var list = ClockSlotList.initial()
        let changed = list.setDesign(ClockSlot.defaultDesignID, id: "slot02")
        #expect(changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func goingBackAndForthRestoresTheSlot() throws {
        var list = ClockSlotList.initial()
        let before = try #require(list.slot(id: "slot02"))
        let there = list.setDesign("classic01", id: "slot02")
        let back = list.setDesign(before.designID, id: "slot02")
        #expect(there && back)
        #expect(list.slot(id: "slot02") == before)
    }

    @Test func anEmptyDesignIsRefused() {
        var list = ClockSlotList.initial()
        let changed = list.setDesign("", id: "slot01")
        #expect(!changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func unknownSlotsAreRefused() {
        var list = ClockSlotList.initial()
        let changed = list.setDesign("classic01", id: "nope")
        #expect(!changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func anUnknownDesignIsKeptAndSurvivesTheJSONRoundTrip() throws {
        var list = ClockSlotList.initial()
        let changed = list.setDesign("futur99", id: "slot04")
        #expect(changed, "la liste ne connaît pas le catalogue : le dessin se replie sur le design par défaut")
        let data = try JSONEncoder().encode(list)
        let decoded = try JSONDecoder().decode(ClockSlotList.self, from: data)
        #expect(decoded.slot(id: "slot04")?.designID == "futur99")
    }
}
