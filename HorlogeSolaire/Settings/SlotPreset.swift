//
//  SlotPreset.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation
import SolarCore

/// Un préréglage : une copie de réglages appliquée à la création d’un slot, sans lien durable
/// (voir le lexique). Il mémorise tout sauf le nom du slot et son lieu. Il vient du fichier
/// `SlotPresets.json`, décodé par `SlotPresetCatalog`.
struct SlotPreset: Identifiable, Equatable, Sendable {
    /// Longueur maximale d’un nom : celle d’un nom de slot (`SlotNameEditor.maxLength`).
    static let maxNameLength = 40

    /// Identifiant stable, jamais affiché, jamais modifié une fois le préréglage livré.
    let id: String
    /// Les noms affichés dans le menu, par code de langue (« en » toujours présent).
    let names: [String: String]
    let timeType: TimeType
    /// La référence du cadran (`designID` du slot) ; un identifiant inconnu donne le design par défaut.
    let reference: String
    /// Le jeu d’aiguilles (`handsID`) ; nil : celui du design.
    let hands: String?
    /// La variante de couleurs (`variantID`) ; nil : celle par défaut du design.
    let variant: String?
    /// Les douze réglages enregistrés d’un slot (toutes les bases de `SlotSettingsKeys`).
    let settings: SlotSettingsSnapshot

    /// Le nom dans une langue (« fr », ou « fr-CH » : la langue de base est essayée ensuite), à défaut en anglais.
    func title(forLanguage language: String?) -> String {
        if let language {
            if let name = names[language] { return name }
            let base = language.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init)
            if let base, let name = names[base] { return name }
        }
        return names["en"] ?? id
    }

    /// Le nom dans la langue de l’app : celle de son interface (première des localisations préférées du
    /// bundle), pas la région de l’appareil (`Locale.current`). Le menu reste ainsi aligné avec le reste de l’interface.
    var title: String {
        title(forLanguage: Bundle.main.preferredLocalizations.first)
    }
}

/// Le contenu de `SlotPresets.json`. Le décodage est tolérant : un préréglage invalide est écarté
/// (et noté dans `rejections`), les autres sont conservés. Les tests, eux, exigent zéro rejet.
struct SlotPresetCatalog: Equatable, Sendable {
    struct Rejection: Equatable, Sendable {
        let id: String?
        let reason: String
    }

    enum DecodeError: Error, Equatable {
        /// Le fichier n’est pas un JSON de la forme attendue.
        case malformed
        /// Le numéro de schéma n’est pas connu de cette version de l’app.
        case unsupportedSchema(Int)
    }

    static let supportedSchemaVersion = 1

    /// Les noms de `dateLine` dans le JSON, pour chaque format de la ligne de date.
    static let dateLineNames: [String: DateLineFormat] = [
        "off": .off,
        "weekdayDayMonthYear": .weekdayDayMonthYear,
        "dayMonthYear": .dayMonthYear,
        "weekdayDayMonth": .weekdayDayMonth,
        "dayMonth": .dayMonth
    ]

    let presets: [SlotPreset]
    let rejections: [Rejection]

    static func decode(_ data: Data) throws -> SlotPresetCatalog {
        let header: Header
        do {
            header = try JSONDecoder().decode(Header.self, from: data)
        } catch {
            throw DecodeError.malformed
        }
        guard header.schemaVersion == supportedSchemaVersion else {
            throw DecodeError.unsupportedSchema(header.schemaVersion)
        }
        let file: PresetFile
        do {
            file = try JSONDecoder().decode(PresetFile.self, from: data)
        } catch {
            throw DecodeError.malformed
        }

        var presets: [SlotPreset] = []
        var rejections: [Rejection] = []
        var seen = Set<String>()
        for entry in file.presets {
            switch entry.outcome {
            case .failure(let error):
                rejections.append(Rejection(id: entry.id, reason: "\(error)"))
            case .success(let fields):
                do {
                    let preset = try make(fields)
                    guard seen.insert(preset.id).inserted else { throw Invalid("duplicate id") }
                    presets.append(preset)
                } catch let invalid as Invalid {
                    rejections.append(Rejection(id: entry.id, reason: invalid.reason))
                } catch {
                    rejections.append(Rejection(id: entry.id, reason: "\(error)"))
                }
            }
        }
        return SlotPresetCatalog(presets: presets, rejections: rejections)
    }

    // MARK: - Du JSON au préréglage

    private struct Invalid: Error {
        let reason: String
        init(_ reason: String) { self.reason = reason }
    }

    private static func make(_ fields: PresetFields) throws -> SlotPreset {
        let id = fields.id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { throw Invalid("id is empty") }

        guard let english = fields.name["en"],
              !english.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Invalid("name.en is missing or empty")
        }
        for (language, text) in fields.name {
            guard !text.isEmpty, text.count <= SlotPreset.maxNameLength else {
                throw Invalid("name.\(language) is empty or longer than \(SlotPreset.maxNameLength) characters")
            }
        }

        guard let timeType = TimeType(rawValue: fields.timeType) else {
            throw Invalid("timeType: unknown value “\(fields.timeType)”")
        }
        guard !fields.reference.isEmpty else { throw Invalid("reference is empty") }
        if let hands = fields.hands, hands.isEmpty { throw Invalid("hands is empty") }
        if let variant = fields.variant, variant.isEmpty { throw Invalid("variant is empty") }

        var values: [String: SlotSettingValue] = [:]

        let dial = fields.dial
        values[PrefKey.cycleHours] = .int(try raw(CycleHours.self, dial.hours, "dial.hours"))
        values[PrefKey.zeroPosition] = .string(try raw(ZeroPosition.self, dial.zeroPosition, "dial.zeroPosition"))
        guard (1...2).contains(dial.numberOfHands) else {
            throw Invalid("dial.numberOfHands must be 1 or 2")
        }
        values[PrefKey.twoHands] = .bool(dial.numberOfHands == 2)
        values[PrefKey.handStyle] = .string(try raw(HandStyle.self, dial.handsStyle, "dial.handsStyle"))
        values[PrefKey.dialBackground] = .string(try raw(DialBackground.self, dial.background, "dial.background"))

        let night = fields.dayAndNight
        values[PrefKey.dayNight] = .string(try raw(DayNightStyle.self, night.indicator, "dayAndNight.indicator"))
        values[PrefKey.nightStartsAt] = .string(try raw(NightStart.self, night.nightStartsAt,
                                                        "dayAndNight.nightStartsAt"))

        let ring = fields.skyRing
        values[PrefKey.ringVisibility] = .string(try raw(RingVisibility.self, ring.show, "skyRing.show"))
        values[PrefKey.ringTransitionDuration] = .int(try raw(RingTransitionDuration.self,
                                                              ring.transitionMinutes, "skyRing.transitionMinutes"))
        values[PrefKey.ringUpTo] = .string(try raw(TwilightLimit.self, ring.upTo, "skyRing.upTo"))
        values[PrefKey.ringGolden] = .bool(ring.goldenHour)

        let info = fields.information
        guard let dateLine = dateLineNames[info.dateLine] else {
            throw Invalid("information.dateLine: unknown value “\(info.dateLine)”")
        }
        var options: DialDisplay = []
        if info.slotName { options.insert(.description) }
        if info.timeReadout { options.insert(.readout) }
        if info.legalTime { options.insert(.legalTime) }
        if info.skyCondition { options.insert(.condition) }
        if info.place { options.insert(.place) }
        if info.skyStrip { options.insert(.skyStrip) }
        if info.secondHand { options.insert(.secondHand) }
        if info.weekdayOnDial { options.insert(.weekday) }
        // Les deux bits inversés : absent = affiché.
        if !info.dateOnDial { options.insert(.dateHidden) }
        if !info.latinHourName { options.insert(.latinNameHidden) }
        options.dateLine = dateLine
        values[DialDisplay.keyBase] = .int(options.rawValue)

        guard Set(values.keys) == Set(SlotSettingsKeys.bases) else {
            throw Invalid("internal: the settings do not cover every base of SlotSettingsKeys")
        }

        return SlotPreset(id: id, names: fields.name, timeType: timeType, reference: fields.reference,
                          hands: fields.hands, variant: fields.variant,
                          settings: SlotSettingsSnapshot(values: values))
    }

    /// Vérifie qu’un texte est une `rawValue` de l’enum, et le rend tel quel.
    private static func raw<T: RawRepresentable>(_ type: T.Type, _ text: String,
                                                 _ field: String) throws -> String where T.RawValue == String {
        guard T(rawValue: text) != nil else { throw Invalid("\(field): unknown value “\(text)”") }
        return text
    }

    private static func raw<T: RawRepresentable>(_ type: T.Type, _ number: Int,
                                                 _ field: String) throws -> Int where T.RawValue == Int {
        guard T(rawValue: number) != nil else { throw Invalid("\(field): unknown value \(number)") }
        return number
    }

    // MARK: - Formes du JSON

    private struct Header: Decodable {
        let schemaVersion: Int
    }

    private struct PresetFile: Decodable {
        let presets: [PresetEntry]
    }

    /// Un préréglage du fichier : son décodage ne lève jamais d’erreur, il garde le résultat.
    private struct PresetEntry: Decodable {
        let id: String?
        let outcome: Result<PresetFields, Error>

        private enum IdKey: String, CodingKey { case id }

        init(from decoder: Decoder) throws {
            id = try? decoder.container(keyedBy: IdKey.self).decode(String.self, forKey: .id)
            outcome = Result { try PresetFields(from: decoder) }
        }
    }

    private struct PresetFields: Decodable {
        let id: String
        let name: [String: String]
        let timeType: String
        let reference: String
        let hands: String?
        let variant: String?
        let dial: DialFields
        let dayAndNight: DayAndNightFields
        let skyRing: SkyRingFields
        let information: InformationFields
    }

    private struct DialFields: Decodable {
        let hours: Int
        let zeroPosition: String
        let numberOfHands: Int
        let handsStyle: String
        let background: String
    }

    private struct DayAndNightFields: Decodable {
        let indicator: String
        let nightStartsAt: String
    }

    private struct SkyRingFields: Decodable {
        let show: String
        let transitionMinutes: Int
        let upTo: String
        let goldenHour: Bool
    }

    private struct InformationFields: Decodable {
        let slotName: Bool
        let timeReadout: Bool
        let legalTime: Bool
        let skyCondition: Bool
        let place: Bool
        let skyStrip: Bool
        let secondHand: Bool
        let dateOnDial: Bool
        let weekdayOnDial: Bool
        let latinHourName: Bool
        let dateLine: String
    }
}
