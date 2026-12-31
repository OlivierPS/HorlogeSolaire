//
//  ClockSlotListHandsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

/// Changer le jeu d’aiguilles d’un slot : seul `handsID` change.
@Suite struct ClockSlotListHandsTests {

    @Test func setHandsChangesOnlyTheHands() throws {
        var list = ClockSlotList.initial()
        let renamed = list.rename(id: "slot03", to: "Soir")
        let changedDesign = list.setDesign("classic01", id: "slot03")
        #expect(renamed && changedDesign)
        let before = try #require(list.slot(id: "slot03"))
        let orderBefore = list.slots.map { $0.id }
        let serialBefore = list.nextSerial

        let changed = list.setHands("breguet", id: "slot03")
        #expect(changed)

        let after = try #require(list.slot(id: "slot03"))
        var expected = before
        expected.handsID = "breguet"
        #expect(after == expected, "nom, design, type d’heure, activité, variante et lieu sont conservés")
        #expect(list.slots.map { $0.id } == orderBefore, "l’ordre ne change pas")
        #expect(list.nextSerial == serialBefore, "le compteur d’identifiants ne bouge pas")
    }

    @Test func nilGivesTheDesignDefaultBack() throws {
        var list = ClockSlotList.initial()
        let set = list.setHands("breguet", id: "slot02")
        let cleared = list.setHands(nil, id: "slot02")
        #expect(set && cleared)
        let slot = try #require(list.slot(id: "slot02"))
        #expect(slot.handsID == nil)
        #expect(list == ClockSlotList.initial())
    }

    @Test func settingTheSameHandsIsAllowed() {
        var list = ClockSlotList.initial()
        let changed = list.setHands(nil, id: "slot02")
        #expect(changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func anEmptyIdentifierIsRefused() {
        var list = ClockSlotList.initial()
        let changed = list.setHands("", id: "slot01")
        #expect(!changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func unknownSlotsAreRefused() {
        var list = ClockSlotList.initial()
        let changed = list.setHands("breguet", id: "nope")
        #expect(!changed)
        #expect(list == ClockSlotList.initial())
    }

    @Test func unknownHandsAreKeptAndSurviveTheJSONRoundTrip() throws {
        var list = ClockSlotList.initial()
        let changed = list.setHands("futur99", id: "slot04")
        #expect(changed, "la liste ne connaît pas les jeux des designs : le dessin se replie sur le défaut")
        let data = try JSONEncoder().encode(list)
        let decoded = try JSONDecoder().decode(ClockSlotList.self, from: data)
        #expect(decoded.slot(id: "slot04")?.handsID == "futur99")
    }
}
