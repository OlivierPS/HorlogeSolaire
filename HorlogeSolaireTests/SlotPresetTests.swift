//
//  SlotPresetTests.swift
//  HorlogeSolaireTests
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Testing
import Foundation
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct SlotPresetTests {

    // MARK: - Fabrique de JSON

    private func basePreset(id: String = "solar") -> [String: Any] {
        let dial: [String: Any] = [
            "hours": 12,
            "zeroPosition": ZeroPosition.bottom.rawValue,
            "numberOfHands": 2,
            "handsStyle": HandStyle.dauphine.rawValue,
            "background": DialBackground.light.rawValue
        ]
        let dayAndNight: [String: Any] = [
            "indicator": DayNightStyle.background.rawValue,
            "nightStartsAt": NightStart.civil.rawValue
        ]
        let skyRing: [String: Any] = [
            "show": RingVisibility.nearTwilight.rawValue,
            "transitionMinutes": 30,
            "upTo": TwilightLimit.nautical.rawValue,
            "goldenHour": true
        ]
        let information: [String: Any] = [
            "slotName": false, "timeReadout": false, "legalTime": false,
            "skyCondition": true, "place": false, "skyStrip": false,
            "secondHand": true, "dateOnDial": false, "weekdayOnDial": false,
            "latinHourName": true, "dateLine": "off"
        ]
        return [
            "id": id,
            "name": ["en": "Solar", "fr": "Solaire"],
            "timeType": TimeType.trueSolar.rawValue,
            "reference": "classic00",
            "dial": dial,
            "dayAndNight": dayAndNight,
            "skyRing": skyRing,
            "information": information
        ]
    }

    /// Change (ou, avec nil, retire) un champ d’une section.
    private func replace(_ preset: inout [String: Any], _ section: String, _ key: String, _ value: Any?) {
        var fields = preset[section] as? [String: Any] ?? [:]
        fields[key] = value
        preset[section] = fields
    }

    private func fileData(schemaVersion: Int = 1, _ presets: [[String: Any]]) -> Data {
        let object: [String: Any] = ["$schema": "SlotPresets.schema.json",
                                     "schemaVersion": schemaVersion,
                                     "presets": presets]
        return try! JSONSerialization.data(withJSONObject: object)
    }

    private func decoded(_ presets: [[String: Any]]) throws -> SlotPresetCatalog {
        try SlotPresetCatalog.decode(fileData(presets))
    }

    // MARK: - Un préréglage valide

    @Test func aValidPresetIsDecodedWithEveryBase() throws {
        let result = try decoded([basePreset()])
        #expect(result.rejections.isEmpty)
        let preset = try #require(result.presets.first)
        #expect(preset.id == "solar")
        #expect(preset.timeType == .trueSolar)
        #expect(preset.reference == "classic00")
        #expect(preset.hands == nil)
        #expect(preset.variant == nil)
        #expect(Set(preset.settings.values.keys) == Set(SlotSettingsKeys.bases))
        #expect(preset.settings.values[PrefKey.cycleHours] == .int(12))
        #expect(preset.settings.values[PrefKey.zeroPosition] == .string(ZeroPosition.bottom.rawValue))
        #expect(preset.settings.values[PrefKey.twoHands] == .bool(true))
        #expect(preset.settings.values[PrefKey.handStyle] == .string(HandStyle.dauphine.rawValue))
        #expect(preset.settings.values[PrefKey.ringTransitionDuration] == .int(30))
        #expect(preset.settings.values[PrefKey.ringUpTo] == .string(TwilightLimit.nautical.rawValue))
        #expect(preset.settings.values[PrefKey.nightStartsAt] == .string(NightStart.civil.rawValue))
        #expect(preset.settings.values[PrefKey.ringGolden] == .bool(true))
    }

    @Test func oneHandIsStoredAsNoSecondHandChoice() throws {
        var latin = basePreset(id: "latin")
        replace(&latin, "dial", "numberOfHands", 1)
        let preset = try #require(try decoded([latin]).presets.first)
        #expect(preset.settings.values[PrefKey.twoHands] == .bool(false))
    }

    @Test func theReferenceHandsAndVariantAreKept() throws {
        var dressed = basePreset()
        dressed["hands"] = "hands01"
        dressed["variant"] = "ivory"
        let preset = try #require(try decoded([dressed]).presets.first)
        #expect(preset.reference == "classic00")
        #expect(preset.hands == "hands01")
        #expect(preset.variant == "ivory")
    }

    // MARK: - Les indications

    @Test func theInformationBecomesTheDisplayBits() throws {
        let preset = try #require(try decoded([basePreset()]).presets.first)
        // condition et trotteuse affichées ; quantième masqué (bit inversé) ; nom de l’heure latine affiché.
        let expected = DialDisplay([.condition, .secondHand, .dateHidden])
        #expect(preset.settings.values[DialDisplay.keyBase] == .int(expected.rawValue))
    }

    @Test func everyIndicationOnGivesEveryBitAndTheDateLine() throws {
        var full = basePreset()
        for key in ["slotName", "timeReadout", "legalTime", "skyCondition", "place", "skyStrip",
                    "secondHand", "dateOnDial", "weekdayOnDial", "latinHourName"] {
            replace(&full, "information", key, true)
        }
        replace(&full, "information", "dateLine", "weekdayDayMonth")
        let preset = try #require(try decoded([full]).presets.first)
        var expected: DialDisplay = [.description, .readout, .legalTime, .condition, .place,
                                     .skyStrip, .secondHand, .weekday]
        expected.dateLine = .weekdayDayMonth
        #expect(preset.settings.values[DialDisplay.keyBase] == .int(expected.rawValue))
        #expect(!expected.contains(.dateHidden))
        #expect(!expected.contains(.latinNameHidden))
    }

    @Test func everyDateLineFormatHasAName() {
        #expect(Set(SlotPresetCatalog.dateLineNames.values) == Set(DateLineFormat.allCases))
    }

    // MARK: - Les rejets

    private typealias Change = (inout [String: Any]) -> Void

    @Test func anInvalidPresetIsRejectedAndTheOthersAreKept() throws {
        let changes: [(String, Change)] = [
            ("missing section", { $0["dial"] = nil }),
            ("missing field", { replace(&$0, "information", "skyCondition", nil) }),
            ("hours as text", { replace(&$0, "dial", "hours", "12") }),
            ("hours unknown", { replace(&$0, "dial", "hours", 6) }),
            ("zero unknown", { replace(&$0, "dial", "zeroPosition", "diagonal") }),
            ("three hands", { replace(&$0, "dial", "numberOfHands", 3) }),
            ("hands style unknown", { replace(&$0, "dial", "handsStyle", "nope") }),
            ("duration unknown", { replace(&$0, "skyRing", "transitionMinutes", 15) }),
            ("ring unknown", { replace(&$0, "skyRing", "show", "sometimes") }),
            ("flag as text", { replace(&$0, "information", "secondHand", "yes") }),
            ("date line unknown", { replace(&$0, "information", "dateLine", "tomorrow") }),
            ("time type unknown", { $0["timeType"] = "sundial" }),
            ("empty id", { $0["id"] = "" }),
            ("name without english", { $0["name"] = ["fr": "Solaire"] }),
            ("name too long", { $0["name"] = ["en": String(repeating: "x", count: 41)] }),
            ("empty reference", { $0["reference"] = "" })
        ]
        for (label, change) in changes {
            var broken = basePreset(id: "broken")
            change(&broken)
            let result = try decoded([broken, basePreset(id: "ok")])
            #expect(result.presets.map(\.id) == ["ok"], "\(label)")
            #expect(result.rejections.count == 1, "\(label)")
        }
    }

    @Test func aDuplicateIdIsRejectedAndTheFirstKept() throws {
        var second = basePreset(id: "solar")
        second["name"] = ["en": "Another"]
        let result = try decoded([basePreset(id: "solar"), second])
        #expect(result.presets.count == 1)
        #expect(result.presets.first?.names["en"] == "Solar")
        #expect(result.rejections.count == 1)
    }

    // MARK: - Le fichier

    @Test func anUnknownSchemaVersionFailsTheWholeFile() {
        #expect(throws: SlotPresetCatalog.DecodeError.unsupportedSchema(2)) {
            _ = try SlotPresetCatalog.decode(fileData(schemaVersion: 2, [basePreset()]))
        }
    }

    @Test func aMalformedFileFailsTheWholeFile() {
        #expect(throws: SlotPresetCatalog.DecodeError.malformed) {
            _ = try SlotPresetCatalog.decode(Data("not json".utf8))
        }
    }

    // MARK: - Les noms

    @Test func theTitleFollowsTheLanguageWithAFallbackToEnglish() throws {
        let preset = try #require(try decoded([basePreset()]).presets.first)
        #expect(preset.title(forLanguage: "fr") == "Solaire")
        #expect(preset.title(forLanguage: "de") == "Solar")
        #expect(preset.title(forLanguage: nil) == "Solar")
        #expect(preset.title(forLanguage: "fr-CH") == "Solaire")
        #expect(preset.title(forLanguage: "fr_FR") == "Solaire")
    }
}
