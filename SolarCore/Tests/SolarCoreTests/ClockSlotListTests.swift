//
//  ClockSlotListTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ClockSlotListTests {

    private func ids(_ list: ClockSlotList) -> [String] { list.slots.map(\.id) }
    private func activeIDs(_ list: ClockSlotList) -> [String] { list.activeSlots.map(\.id) }
    private func timeTypes(_ list: ClockSlotList) -> [TimeType] { list.slots.map(\.timeType) }
    private func allActive(_ list: ClockSlotList) -> Bool { list.slots.allSatisfy(\.isActive) }

    // MARK: - Construction

    @Test func initialListHasTheFourOriginalSlotsInScrollOrder() {
        let list = ClockSlotList.initial()
        #expect(ids(list) == ["trueSolar00", "meanSolar00", "latin00", "legal00"])
        #expect(timeTypes(list) == TimeType.allCases)
        #expect(allActive(list))
        #expect(list.nextSerial == 1)
    }

    @Test func invalidListsAreRefused() {
        #expect(ClockSlotList(slots: []) == nil, "au moins un slot")
        let duplicate = [ClockSlot.historical(.latin), ClockSlot.historical(.latin)]
        #expect(ClockSlotList(slots: duplicate) == nil, "identifiants uniques")
        let inactive = ClockSlot(id: "slot01", timeType: .legal, isActive: false)
        #expect(ClockSlotList(slots: [inactive]) == nil, "au moins un slot actif")
        let many = (1...(ClockSlotList.maxCount + 1)).map {
            ClockSlot(id: ClockSlot.generatedID(serial: $0), timeType: .legal)
        }
        #expect(ClockSlotList(slots: many) == nil, "plafond")
        #expect(ClockSlotList(slots: Array(many.prefix(ClockSlotList.maxCount))) != nil)
    }

    @Test func counterStartsAboveExistingSerials() throws {
        let slots = [ClockSlot.historical(.legal), ClockSlot(id: "slot07", timeType: .latin)]
        let list = try #require(ClockSlotList(slots: slots, nextSerial: 1))
        #expect(list.nextSerial == 8)
    }

    // MARK: - Ajout et plafond

    @Test func addAppendsAnActiveSlotWithAnOpaqueIdentifier() throws {
        var list = ClockSlotList.initial()
        let result = list.add(timeType: .latin, name: " Nuit ", place: .greenwich)
        let added = try #require(result)
        #expect(added.id == "slot01")
        #expect(added.name == "Nuit")
        #expect(added.place == .greenwich)
        #expect(added.isActive)
        #expect(list.slots.last == added)
        #expect(list.count == 5)
    }

    @Test func identifiersAreNeverReused() throws {
        var list = ClockSlotList.initial()
        let firstResult = list.add(timeType: .legal)
        let first = try #require(firstResult)
        let removed = list.remove(id: first.id)
        #expect(removed)
        let secondResult = list.add(timeType: .legal)
        let second = try #require(secondResult)
        #expect(first.id == "slot01")
        #expect(second.id == "slot02")
    }

    @Test func capIsEnforced() {
        var list = ClockSlotList.initial()
        while list.canAdd {
            let added = list.add(timeType: .trueSolar)
            #expect(added != nil)
        }
        #expect(list.count == ClockSlotList.maxCount)
        let extra = list.add(timeType: .legal)
        #expect(extra == nil)
        let copy = list.duplicate(id: "legal00")
        #expect(copy == nil)
        #expect(list.count == ClockSlotList.maxCount)
        #expect(Set(ids(list)).count == ClockSlotList.maxCount)
    }

    // MARK: - Suppression

    @Test func removeTakesOutASlot() {
        var list = ClockSlotList.initial()
        let removed = list.remove(id: "meanSolar00")
        #expect(removed)
        #expect(ids(list) == ["trueSolar00", "latin00", "legal00"])
    }

    @Test func removeRefusesTheLastSlot() throws {
        var list = try #require(ClockSlotList(slots: [ClockSlot.historical(.legal)]))
        let removed = list.remove(id: "legal00")
        #expect(!removed)
        #expect(list.count == 1)
    }

    @Test func removeRefusesTheLastActiveSlot() throws {
        let slots = [ClockSlot.historical(.latin),
                     ClockSlot(id: "slot01", timeType: .legal, isActive: false)]
        var list = try #require(ClockSlotList(slots: slots))
        let lastActive = list.remove(id: "latin00")
        #expect(!lastActive, "le dernier slot actif reste")
        let inactive = list.remove(id: "slot01")
        #expect(inactive, "un slot inactif peut partir")
    }

    @Test func removeRefusesAnUnknownIdentifier() {
        var list = ClockSlotList.initial()
        let removed = list.remove(id: "nope")
        #expect(!removed)
        #expect(list.count == 4)
    }

    // MARK: - Ordre

    @Test func moveChangesTheOrder() {
        var list = ClockSlotList.initial()
        let toFront = list.move(id: "legal00", to: 0)
        #expect(toFront)
        #expect(ids(list) == ["legal00", "trueSolar00", "meanSolar00", "latin00"])
        let toEnd = list.move(id: "legal00", to: 3)
        #expect(toEnd)
        #expect(ids(list) == ["trueSolar00", "meanSolar00", "latin00", "legal00"])
    }

    @Test func moveRefusesBadInput() {
        var list = ClockSlotList.initial()
        let tooHigh = list.move(id: "legal00", to: 4)
        let negative = list.move(id: "legal00", to: -1)
        let unknown = list.move(id: "nope", to: 0)
        let samePlace = list.move(id: "latin00", to: 2)
        #expect(!tooHigh)
        #expect(!negative)
        #expect(!unknown)
        #expect(samePlace, "même position : rien à faire, mais permis")
        #expect(ids(list) == ["trueSolar00", "meanSolar00", "latin00", "legal00"])
    }

    // MARK: - Activation

    @Test func setActiveRefusesToDeactivateTheLastActiveSlot() {
        var list = ClockSlotList.initial()
        let first = list.setActive(false, id: "trueSolar00")
        let second = list.setActive(false, id: "meanSolar00")
        let third = list.setActive(false, id: "latin00")
        let last = list.setActive(false, id: "legal00")
        #expect(first && second && third)
        #expect(!last)
        #expect(list.activeCount == 1)
        let reactivated = list.setActive(true, id: "latin00")
        let deactivated = list.setActive(false, id: "legal00")
        #expect(reactivated)
        #expect(deactivated)
        #expect(activeIDs(list) == ["latin00"])
    }

    @Test func setActiveIsIdempotentAndRejectsUnknownIdentifiers() {
        var list = ClockSlotList.initial()
        let again = list.setActive(true, id: "latin00")
        let unknown = list.setActive(true, id: "nope")
        #expect(again)
        #expect(!unknown)
        #expect(list.activeCount == 4)
    }

    // MARK: - Nom

    @Test func renameSetsAndClearsTheName() {
        var list = ClockSlotList.initial()
        let set = list.rename(id: "latin00", to: "  Mon latin ")
        #expect(set)
        #expect(list.slot(id: "latin00")?.name == "Mon latin")
        let blank = list.rename(id: "latin00", to: "   ")
        #expect(blank)
        #expect(list.slot(id: "latin00")?.name == nil)
        let again = list.rename(id: "latin00", to: "Autre")
        let cleared = list.rename(id: "latin00", to: nil)
        #expect(again && cleared)
        #expect(list.slot(id: "latin00")?.name == nil)
        let unknown = list.rename(id: "nope", to: "x")
        #expect(!unknown)
    }

    // MARK: - Duplication

    @Test func duplicateInsertsACopyAfterTheOriginal() throws {
        var list = ClockSlotList.initial()
        let renamed = list.rename(id: "latin00", to: "Soir")
        #expect(renamed)
        let result = list.duplicate(id: "latin00")
        let copy = try #require(result)
        #expect(copy.id == "slot01")
        #expect(ids(list) == ["trueSolar00", "meanSolar00", "latin00", "slot01", "legal00"])
        #expect(copy.name == "Soir")
        #expect(copy.timeType == .latin)
        #expect(copy.isActive)
        let unknown = list.duplicate(id: "nope")
        #expect(unknown == nil)
    }

    // MARK: - Navigation

    @Test func navigationWrapsAround() {
        let list = ClockSlotList.initial()
        #expect(list.next(after: "trueSolar00").id == "meanSolar00")
        #expect(list.next(after: "legal00").id == "trueSolar00", "retour au début")
        #expect(list.previous(before: "trueSolar00").id == "legal00", "retour à la fin")
        #expect(list.previous(before: "latin00").id == "meanSolar00")
    }

    @Test func navigationSkipsInactiveSlots() {
        var list = ClockSlotList.initial()
        let changed = list.setActive(false, id: "meanSolar00")
        #expect(changed)
        #expect(list.next(after: "trueSolar00").id == "latin00")
        #expect(list.previous(before: "latin00").id == "trueSolar00")
    }

    @Test func navigationFromAnInactiveSlotGoesToTheNeighbour() {
        var list = ClockSlotList.initial()
        let changed = list.setActive(false, id: "meanSolar00")
        #expect(changed)
        #expect(list.next(after: "meanSolar00").id == "latin00")
        #expect(list.previous(before: "meanSolar00").id == "trueSolar00")
    }

    @Test func navigationWithASingleActiveSlotStaysPut() throws {
        let slots = [ClockSlot.historical(.latin),
                     ClockSlot(id: "slot01", timeType: .legal, isActive: false)]
        let list = try #require(ClockSlotList(slots: slots))
        #expect(list.next(after: "latin00").id == "latin00")
        #expect(list.previous(before: "latin00").id == "latin00")
    }

    @Test func navigationFromAnUnknownIdentifierGivesTheFirstActiveSlot() {
        var list = ClockSlotList.initial()
        let changed = list.setActive(false, id: "trueSolar00")
        #expect(changed)
        #expect(list.next(after: "nope").id == "meanSolar00")
        #expect(list.previous(before: "nope").id == "meanSolar00")
    }

    /// Même algorithme que `EnabledDials.step` (app, version 1) : la navigation des quatre slots
    /// d’origine doit donner exactement les mêmes résultats, pour toutes les combinaisons de cadrans désactivés.
    @Test func navigationMatchesTheOriginalDialsBehaviour() throws {
        func legacyStep(from dial: TimeType, disabled: Set<TimeType>, by direction: Int) -> TimeType {
            let all = TimeType.allCases
            guard var index = all.firstIndex(of: dial) else { return dial }
            for _ in all.indices {
                index = (index + direction + all.count) % all.count
                if !disabled.contains(all[index]) { return all[index] }
            }
            return dial
        }
        let all = TimeType.allCases
        for mask in 0..<((1 << all.count) - 1) {
            var disabled = Set<TimeType>()
            var slots: [ClockSlot] = []
            for (offset, type) in all.enumerated() {
                var slot = ClockSlot.historical(type)
                if (mask >> offset) & 1 == 1 {
                    slot.isActive = false
                    disabled.insert(type)
                }
                slots.append(slot)
            }
            let list = try #require(ClockSlotList(slots: slots))
            for type in all {
                let id = ClockSlot.historicalID(for: type)
                let forward = legacyStep(from: type, disabled: disabled, by: 1)
                let backward = legacyStep(from: type, disabled: disabled, by: -1)
                #expect(list.next(after: id).id == ClockSlot.historicalID(for: forward),
                        "mask \(mask), next after \(type)")
                #expect(list.previous(before: id).id == ClockSlot.historicalID(for: backward),
                        "mask \(mask), previous before \(type)")
            }
        }
    }

    // MARK: - JSON

    @Test func roundTripKeepsTheListAndWritesTheSchemaNumber() throws {
        var list = ClockSlotList.initial()
        let added = list.add(timeType: .latin, name: "Nuit", place: .greenwich)
        let changed = list.setActive(false, id: "meanSolar00")
        #expect(added != nil)
        #expect(changed)
        let data = try JSONEncoder().encode(list)
        let decoded = try JSONDecoder().decode(ClockSlotList.self, from: data)
        #expect(decoded == list)
        let raw = try JSONSerialization.jsonObject(with: data)
        let object = try #require(raw as? [String: Any])
        #expect(object["schema"] as? Int == ClockSlotList.schemaVersion)
    }

    @Test func decodingSkipsUnreadableAndDuplicateSlots() throws {
        let json = """
        {"schema":1,"nextSerial":3,"slots":[
          {"id":"latin00","timeType":"latin"},
          {"id":"slot01","timeType":"martian"},
          {"id":"latin00","timeType":"legal"},
          {"id":"slot02","timeType":"legal","name":"Ok"}]}
        """
        let list = try JSONDecoder().decode(ClockSlotList.self, from: Data(json.utf8))
        #expect(ids(list) == ["latin00", "slot02"])
        #expect(list.slot(id: "latin00")?.timeType == .latin, "le premier des doublons l’emporte")
        #expect(list.slot(id: "slot02")?.name == "Ok")
    }

    @Test func decodingRestoresTheInvariants() throws {
        let noneActive = #"{"slots":[{"id":"a","timeType":"latin","isActive":false},{"id":"b","timeType":"legal","isActive":false}]}"#
        let list = try JSONDecoder().decode(ClockSlotList.self, from: Data(noneActive.utf8))
        #expect(activeIDs(list) == ["a"], "le premier slot redevient actif")

        let empty = try JSONDecoder().decode(ClockSlotList.self, from: Data(#"{"slots":[]}"#.utf8))
        #expect(empty == .initial())
        let missing = try JSONDecoder().decode(ClockSlotList.self, from: Data("{}".utf8))
        #expect(missing == .initial())

        let many = (1...(ClockSlotList.maxCount + 5))
            .map { #"{"id":"slot\#($0)","timeType":"legal"}"# }
            .joined(separator: ",")
        let capped = try JSONDecoder().decode(ClockSlotList.self,
                                              from: Data(#"{"slots":[\#(many)]}"#.utf8))
        #expect(capped.count == ClockSlotList.maxCount)
    }

    @Test func decodingRaisesTheCounterAboveExistingIdentifiers() throws {
        let json = #"{"nextSerial":1,"slots":[{"id":"slot09","timeType":"latin"}]}"#
        var list = try JSONDecoder().decode(ClockSlotList.self, from: Data(json.utf8))
        #expect(list.nextSerial == 10)
        let added = list.add(timeType: .legal)
        #expect(added?.id == "slot10")
    }

    @Test func nonObjectJSONFailsToDecode() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(ClockSlotList.self, from: Data("[1,2]".utf8))
        }
    }
}
