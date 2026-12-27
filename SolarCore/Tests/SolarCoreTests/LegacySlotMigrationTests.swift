//
//  LegacySlotMigrationTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct LegacySlotMigrationTests {

    private func activeTypes(_ list: ClockSlotList) -> [TimeType] { list.activeSlots.map { $0.timeType } }
    private func slotTypes(_ list: ClockSlotList) -> [TimeType] { list.slots.map { $0.timeType } }
    private func currentType(_ result: MigratedSlots) -> TimeType? {
        result.list.slot(id: result.currentID)?.timeType
    }

    // MARK: - Installation neuve

    @Test func freshInstallGetsOneSlotPerTimeTypeInTheCurrentOrder() {
        let result = LegacySlotMigration.migrate(disabledRaw: nil, savedDialRaw: nil)
        #expect(result.list == .initial())
        #expect(slotTypes(result.list) == TimeType.allCases)
        #expect(activeTypes(result.list) == TimeType.allCases)
        #expect(currentType(result) == .trueSolar)
        #expect(result.list.nextSerial == 5)
    }

    @Test func eachOldTimeTypeMapsToItsOwnSlot() {
        let result = LegacySlotMigration.migrate(disabledRaw: nil, savedDialRaw: nil)
        #expect(result.slotID(for: .trueSolar) == "slot01")
        #expect(result.slotID(for: .meanSolar) == "slot02")
        #expect(result.slotID(for: .latin) == "slot03")
        #expect(result.slotID(for: .legal) == "slot04")
    }

    @Test func emptyValuesAreTheSameAsMissingOnes() {
        let result = LegacySlotMigration.migrate(disabledRaw: "", savedDialRaw: "")
        #expect(result == LegacySlotMigration.migrate(disabledRaw: nil, savedDialRaw: nil))
    }

    // MARK: - dials.disabled

    @Test func disabledTypesBecomeInactiveSlots() {
        let result = LegacySlotMigration.migrate(disabledRaw: "meanSolar,legal", savedDialRaw: "latin")
        #expect(slotTypes(result.list) == TimeType.allCases, "l’ordre ne change pas")
        #expect(activeTypes(result.list) == [.trueSolar, .latin])
        #expect(result.list.slot(id: "slot02")?.isActive == false)
        #expect(result.list.slot(id: "slot04")?.isActive == false)
        #expect(currentType(result) == .latin)
    }

    @Test func unknownAndEmptyEntriesAreIgnored() {
        let result = LegacySlotMigration.migrate(disabledRaw: "foo,latin,,bar", savedDialRaw: nil)
        #expect(activeTypes(result.list) == [.trueSolar, .meanSolar, .legal])
    }

    @Test func disablingEverythingIsReadAsDisablingNothing() {
        let all = TimeType.allCases.map { $0.rawValue }.joined(separator: ",")
        let result = LegacySlotMigration.migrate(disabledRaw: all, savedDialRaw: nil)
        #expect(activeTypes(result.list) == TimeType.allCases)
    }

    // MARK: - clock.dial

    @Test func savedDialIsKeptWhenItIsActive() {
        let result = LegacySlotMigration.migrate(disabledRaw: "trueSolar", savedDialRaw: "legal")
        #expect(currentType(result) == .legal)
    }

    @Test func savedDialPointingAtADisabledOneMovesToTheNextActiveSlot() {
        let middle = LegacySlotMigration.migrate(disabledRaw: "latin", savedDialRaw: "latin")
        #expect(currentType(middle) == .legal)
        let wrap = LegacySlotMigration.migrate(disabledRaw: "legal", savedDialRaw: "legal")
        #expect(currentType(wrap) == .trueSolar, "retour au début")
        let skip = LegacySlotMigration.migrate(disabledRaw: "meanSolar,latin", savedDialRaw: "meanSolar")
        #expect(currentType(skip) == .legal)
    }

    @Test func missingOrUnknownSavedDialMeansTrueSolar() {
        let unknown = LegacySlotMigration.migrate(disabledRaw: nil, savedDialRaw: "martian")
        #expect(currentType(unknown) == .trueSolar)
        let retired = LegacySlotMigration.migrate(disabledRaw: nil, savedDialRaw: "latinSunrise")
        #expect(currentType(retired) == .trueSolar)
    }

    @Test func unknownSavedDialWithTrueSolarDisabledMovesOn() {
        let result = LegacySlotMigration.migrate(disabledRaw: "trueSolar", savedDialRaw: "martian")
        #expect(currentType(result) == .meanSolar)
    }

    // MARK: - Migration relancée

    @Test func runningTheMigrationAgainGivesTheSameResult() {
        let first = LegacySlotMigration.migrate(disabledRaw: "latin,legal", savedDialRaw: "meanSolar")
        let second = LegacySlotMigration.migrate(disabledRaw: "latin,legal", savedDialRaw: "meanSolar")
        #expect(first == second)
    }

    @Test func migratedListSurvivesAJSONRoundTrip() throws {
        let result = LegacySlotMigration.migrate(disabledRaw: "latin", savedDialRaw: "legal")
        let data = try JSONEncoder().encode(result.list)
        let decoded = try JSONDecoder().decode(ClockSlotList.self, from: data)
        #expect(decoded == result.list)
    }

    // MARK: - Même résultat que la version 1

    /// Pour toutes les combinaisons de types d’heure désactivés et de dernier type affiché :
    /// le slot affiché est celui que montrait la version 1 (`EnabledDials`), et les slots actifs sont les mêmes.
    @Test func migrationMatchesTheOriginalDialsBehaviour() {
        func legacyStep(from dial: TimeType, disabled: Set<TimeType>, by direction: Int) -> TimeType {
            let all = TimeType.allCases
            guard var index = all.firstIndex(of: dial) else { return dial }
            for _ in all.indices {
                index = (index + direction + all.count) % all.count
                if !disabled.contains(all[index]) { return all[index] }
            }
            return dial
        }
        func legacyDisplayed(saved: TimeType, disabled: Set<TimeType>) -> TimeType {
            disabled.contains(saved) ? legacyStep(from: saved, disabled: disabled, by: 1) : saved
        }

        let all = TimeType.allCases
        for mask in 0..<(1 << all.count) {
            var disabledTypes: [TimeType] = []
            for (offset, type) in all.enumerated() where (mask >> offset) & 1 == 1 {
                disabledTypes.append(type)
            }
            let raw = disabledTypes.map { $0.rawValue }.joined(separator: ",")
            let effective: Set<TimeType> = disabledTypes.count < all.count ? Set(disabledTypes) : []
            let expectedActive = all.filter { !effective.contains($0) }
            for saved in all {
                let result = LegacySlotMigration.migrate(disabledRaw: raw, savedDialRaw: saved.rawValue)
                let expected = legacyDisplayed(saved: saved, disabled: effective)
                let shown = currentType(result)
                let actual = activeTypes(result.list)
                #expect(shown == expected, "mask \(mask), saved \(saved)")
                #expect(actual == expectedActive, "mask \(mask)")
            }
        }
    }
}
