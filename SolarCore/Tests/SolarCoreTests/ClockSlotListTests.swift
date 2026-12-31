//
//  ClockSlotListTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

/// Dans la liste initiale : `slot01` = solaire vrai, `slot02` = solaire moyen, `slot03` = latin,
/// `slot04` = légal (l’ordre de défilement d’origine).
@Suite struct ClockSlotListTests {

    private func ids(_ list: ClockSlotList) -> [String] { list.slots.map { $0.id } }
    private func activeIDs(_ list: ClockSlotList) -> [String] { list.activeSlots.map { $0.id } }
    private func timeTypes(_ list: ClockSlotList) -> [TimeType] { list.slots.map { $0.timeType } }
    private func allActive(_ list: ClockSlotList) -> Bool { list.slots.allSatisfy { $0.isActive } }

    private func make(_ serial: Int, _ type: TimeType, active: Bool = true) -> ClockSlot {
        ClockSlot(id: ClockSlot.generatedID(serial: serial), timeType: type, isActive: active)
    }

    // MARK: - Construction

    @Test func initialListHasOneOpaqueSlotPerTimeTypeInScrollOrder() {
        let list = ClockSlotList.initial()
        #expect(ids(list) == ["slot01", "slot02", "slot03", "slot04"])
        #expect(timeTypes(list) == TimeType.allCases)
        #expect(allActive(list))
        #expect(list.nextSerial == 5)
    }

    @Test func invalidListsAreRefused() {
        #expect(ClockSlotList(slots: []) == nil, "au moins un slot")
        #expect(ClockSlotList(slots: [make(3, .latin), make(3, .legal)]) == nil, "identifiants uniques")
        #expect(ClockSlotList(slots: [make(1, .legal, active: false)]) == nil, "au moins un slot actif")
        let many = (1...(ClockSlotList.maxCount + 1)).map { make($0, .legal) }
        #expect(ClockSlotList(slots: many) == nil, "plafond")
        #expect(ClockSlotList(slots: Array(many.prefix(ClockSlotList.maxCount))) != nil)
    }

    @Test func counterStartsAboveExistingSerials() throws {
        let list = try #require(ClockSlotList(slots: [make(4, .legal), make(7, .latin)], nextSerial: 1))
        #expect(list.nextSerial == 8)
    }

    // MARK: - Ajout et plafond

    @Test func addAppendsAnActiveSlotWithAnOpaqueIdentifier() throws {
        var list = ClockSlotList.initial()
        let result = list.add(timeType: .latin, name: " Nuit ", place: .greenwich)
        let added = try #require(result)
        #expect(added.id == "slot05")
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
        #expect(first.id == "slot05")
        #expect(second.id == "slot06")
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
        let copy = list.duplicate(id: "slot04")
        #expect(copy == nil)
        #expect(list.count == ClockSlotList.maxCount)
        #expect(Set(ids(list)).count == ClockSlotList.maxCount)
    }

    // MARK: - Suppression

    @Test func removeTakesOutASlot() {
        var list = ClockSlotList.initial()
        let removed = list.remove(id: "slot02")
        #expect(removed)
        #expect(ids(list) == ["slot01", "slot03", "slot04"])
    }

    @Test func removeRefusesTheLastSlot() throws {
        var list = try #require(ClockSlotList(slots: [make(4, .legal)]))
        let removed = list.remove(id: "slot04")
        #expect(!removed)
        #expect(list.count == 1)
    }

    @Test func removeRefusesTheLastActiveSlot() throws {
        var list = try #require(ClockSlotList(slots: [make(3, .latin), make(5, .legal, active: false)]))
        let lastActive = list.remove(id: "slot03")
        #expect(!lastActive, "le dernier slot actif reste")
        let inactive = list.remove(id: "slot05")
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
        let toFront = list.move(id: "slot04", to: 0)
        #expect(toFront)
        #expect(ids(list) == ["slot04", "slot01", "slot02", "slot03"])
        let toEnd = list.move(id: "slot04", to: 3)
        #expect(toEnd)
        #expect(ids(list) == ["slot01", "slot02", "slot03", "slot04"])
    }

    @Test func moveRefusesBadInput() {
        var list = ClockSlotList.initial()
        let tooHigh = list.move(id: "slot04", to: 4)
        let negative = list.move(id: "slot04", to: -1)
        let unknown = list.move(id: "nope", to: 0)
        let samePlace = list.move(id: "slot03", to: 2)
        #expect(!tooHigh)
        #expect(!negative)
        #expect(!unknown)
        #expect(samePlace, "même position : rien à faire, mais permis")
        #expect(ids(list) == ["slot01", "slot02", "slot03", "slot04"])
    }

    @Test func moveOntoPutsTheSlotAfterTheTargetWhenMovingDown() {
        var list = ClockSlotList.initial()
        let moved = list.move(id: "slot01", onto: "slot03")
        #expect(moved)
        #expect(ids(list) == ["slot02", "slot03", "slot01", "slot04"])
    }

    @Test func moveOntoPutsTheSlotBeforeTheTargetWhenMovingUp() {
        var list = ClockSlotList.initial()
        let moved = list.move(id: "slot04", onto: "slot02")
        #expect(moved)
        #expect(ids(list) == ["slot01", "slot04", "slot02", "slot03"])
    }

    @Test func moveOntoKeepsTheScrollOrderOfActiveSlotsWhenInactiveOnesAreInBetween() {
        var list = ClockSlotList.initial()
        let deactivated = list.setActive(false, id: "slot02")
        #expect(deactivated)
        let down = list.move(id: "slot01", onto: "slot03")
        #expect(down)
        #expect(ids(list) == ["slot02", "slot03", "slot01", "slot04"])
        #expect(activeIDs(list) == ["slot03", "slot01", "slot04"])
        let up = list.move(id: "slot04", onto: "slot03")
        #expect(up)
        #expect(activeIDs(list) == ["slot04", "slot03", "slot01"])
        let inactive = list.slot(id: "slot02")
        #expect(inactive?.isActive == false, "un slot inactif reste inactif")
    }

    @Test func moveOntoRefusesUnknownIdentifiersAndAllowsTheSameSlot() {
        var list = ClockSlotList.initial()
        let unknownSlot = list.move(id: "nope", onto: "slot01")
        let unknownTarget = list.move(id: "slot01", onto: "nope")
        let sameSlot = list.move(id: "slot03", onto: "slot03")
        #expect(!unknownSlot)
        #expect(!unknownTarget)
        #expect(sameSlot, "même slot : rien à faire, mais permis")
        #expect(list == ClockSlotList.initial())
    }

    @Test func moveOntoKeepsTheInvariants() {
        var list = ClockSlotList.initial()
        let deactivated = list.setActive(false, id: "slot03")
        #expect(deactivated)
        let before = list
        let moved = list.move(id: "slot02", onto: "slot04")
        #expect(moved)
        #expect(Set(ids(list)) == Set(ids(before)))
        #expect(list.count == before.count)
        #expect(list.activeCount == before.activeCount)
        #expect(list.nextSerial == before.nextSerial)
        #expect(list.slot(id: "slot02") == before.slot(id: "slot02"), "le slot lui-même ne change pas")
    }

    // MARK: - Activation

    @Test func setActiveRefusesToDeactivateTheLastActiveSlot() {
        var list = ClockSlotList.initial()
        let first = list.setActive(false, id: "slot01")
        let second = list.setActive(false, id: "slot02")
        let third = list.setActive(false, id: "slot03")
        let last = list.setActive(false, id: "slot04")
        #expect(first && second && third)
        #expect(!last)
        #expect(list.activeCount == 1)
        let reactivated = list.setActive(true, id: "slot03")
        let deactivated = list.setActive(false, id: "slot04")
        #expect(reactivated)
        #expect(deactivated)
        #expect(activeIDs(list) == ["slot03"])
    }

    @Test func setActiveIsIdempotentAndRejectsUnknownIdentifiers() {
        var list = ClockSlotList.initial()
        let again = list.setActive(true, id: "slot03")
        let unknown = list.setActive(true, id: "nope")
        #expect(again)
        #expect(!unknown)
        #expect(list.activeCount == 4)
    }

    // MARK: - Nom

    @Test func renameSetsAndClearsTheName() {
        var list = ClockSlotList.initial()
        let set = list.rename(id: "slot03", to: "  Mon latin ")
        #expect(set)
        #expect(list.slot(id: "slot03")?.name == "Mon latin")
        let blank = list.rename(id: "slot03", to: "   ")
        #expect(blank)
        #expect(list.slot(id: "slot03")?.name == nil)
        let again = list.rename(id: "slot03", to: "Autre")
        let cleared = list.rename(id: "slot03", to: nil)
        #expect(again && cleared)
        #expect(list.slot(id: "slot03")?.name == nil)
        let unknown = list.rename(id: "nope", to: "x")
        #expect(!unknown)
    }

    // MARK: - Duplication

    @Test func duplicateInsertsACopyAfterTheOriginal() throws {
        var list = ClockSlotList.initial()
        let renamed = list.rename(id: "slot03", to: "Soir")
        #expect(renamed)
        let result = list.duplicate(id: "slot03")
        let copy = try #require(result)
        #expect(copy.id == "slot05")
        #expect(ids(list) == ["slot01", "slot02", "slot03", "slot05", "slot04"])
        #expect(copy.name == "Soir")
        #expect(copy.timeType == .latin)
        #expect(copy.isActive)
        let unknown = list.duplicate(id: "nope")
        #expect(unknown == nil)
    }

    // MARK: - Navigation

    @Test func navigationWrapsAround() {
        let list = ClockSlotList.initial()
        #expect(list.next(after: "slot01").id == "slot02")
        #expect(list.next(after: "slot04").id == "slot01", "retour au début")
        #expect(list.previous(before: "slot01").id == "slot04", "retour à la fin")
        #expect(list.previous(before: "slot03").id == "slot02")
    }

    @Test func navigationSkipsInactiveSlots() {
        var list = ClockSlotList.initial()
        let changed = list.setActive(false, id: "slot02")
        #expect(changed)
        #expect(list.next(after: "slot01").id == "slot03")
        #expect(list.previous(before: "slot03").id == "slot01")
    }

    @Test func navigationFromAnInactiveSlotGoesToTheNeighbour() {
        var list = ClockSlotList.initial()
        let changed = list.setActive(false, id: "slot02")
        #expect(changed)
        #expect(list.next(after: "slot02").id == "slot03")
        #expect(list.previous(before: "slot02").id == "slot01")
    }

    @Test func navigationWithASingleActiveSlotStaysPut() throws {
        let list = try #require(ClockSlotList(slots: [make(3, .latin), make(5, .legal, active: false)]))
        #expect(list.next(after: "slot03").id == "slot03")
        #expect(list.previous(before: "slot03").id == "slot03")
    }

    @Test func navigationFromAnUnknownIdentifierGivesTheFirstActiveSlot() {
        var list = ClockSlotList.initial()
        let changed = list.setActive(false, id: "slot01")
        #expect(changed)
        #expect(list.next(after: "nope").id == "slot02")
        #expect(list.previous(before: "nope").id == "slot02")
    }

    /// Référence indépendante : un pas de navigation sur les quatre types d’heure, avec retour au début.
    /// La navigation des quatre slots d’origine doit donner exactement les mêmes résultats, pour toutes
    /// les combinaisons de slots désactivés.
    @Test func navigationMatchesTheOriginalDialsBehaviour() throws {
        func legacyStep(from timeType: TimeType, disabled: Set<TimeType>, by direction: Int) -> TimeType {
            let all = TimeType.allCases
            guard var index = all.firstIndex(of: timeType) else { return timeType }
            for _ in all.indices {
                index = (index + direction + all.count) % all.count
                if !disabled.contains(all[index]) { return all[index] }
            }
            return timeType
        }
        let all = TimeType.allCases
        let base = ClockSlotList.initial().slots
        let idOf = Dictionary(uniqueKeysWithValues: base.map { ($0.timeType, $0.id) })
        for mask in 0..<((1 << all.count) - 1) {
            var disabled = Set<TimeType>()
            var slots = base
            for (offset, type) in all.enumerated() where (mask >> offset) & 1 == 1 {
                slots[offset].isActive = false
                disabled.insert(type)
            }
            let list = try #require(ClockSlotList(slots: slots, nextSerial: 5))
            for type in all {
                let id = idOf[type] ?? ""
                let forward = idOf[legacyStep(from: type, disabled: disabled, by: 1)]
                let backward = idOf[legacyStep(from: type, disabled: disabled, by: -1)]
                #expect(list.next(after: id).id == forward, "mask \(mask), next after \(type)")
                #expect(list.previous(before: id).id == backward, "mask \(mask), previous before \(type)")
            }
        }
    }

    // MARK: - JSON

    @Test func roundTripKeepsTheListAndWritesTheSchemaNumber() throws {
        var list = ClockSlotList.initial()
        let added = list.add(timeType: .latin, name: "Nuit", place: .greenwich)
        let changed = list.setActive(false, id: "slot02")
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
          {"id":"slot03","timeType":"latin"},
          {"id":"slot01","timeType":"martian"},
          {"id":"slot03","timeType":"legal"},
          {"id":"slot02","timeType":"legal","name":"Ok"}]}
        """
        let list = try JSONDecoder().decode(ClockSlotList.self, from: Data(json.utf8))
        #expect(ids(list) == ["slot03", "slot02"])
        #expect(list.slot(id: "slot03")?.timeType == .latin, "le premier des doublons l’emporte")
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
