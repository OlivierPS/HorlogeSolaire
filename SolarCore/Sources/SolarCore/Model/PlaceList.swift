//
//  PlaceList.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation

/// La liste ordonnée des lieux mémorisés (hors Home location, qui est enregistrée à part).
/// Type pur : aucune dépendance à l’interface ni aux préférences.
///
/// Invariants, garantis par chaque opération :
/// - de 0 à `maxCount` lieux, aux identifiants uniques ;
/// - chaque lieu est valide et nommé (`SavedPlace`).
///
/// Un lieu qui en recoupe un autre (`PlaceRecord.isSamePlace(as:)`) est refusé à l’ajout, mais la lecture
/// du JSON ne l’écarte pas. Les opérations refusées (`false` ou `nil`) ne changent rien.
/// Les identifiants viennent d’un compteur qui ne recule jamais : celui d’un lieu supprimé n’est pas réutilisé.
public struct PlaceList: Sendable, Equatable, Codable {
    /// Plafond du nombre de lieux mémorisés.
    public static let maxCount = 10
    /// Version du format enregistré (voir `encode(to:)`).
    public static let schemaVersion = 1

    /// Pourquoi un lieu ne peut pas être ajouté (dans l’ordre où on le vérifie).
    public enum AddRefusal: Sendable, Equatable {
        /// Coordonnées ou fuseau invalides.
        case invalidPlace
        /// Pas de nom : le bouton n’aurait pas d’étiquette.
        case missingName
        /// C’est la Home location : décidé par `PlaceMemory` (`PlaceList` ne la connaît pas).
        case isHome
        /// Un lieu mémorisé est déjà le même (`isSamePlace(as:)`).
        case alreadyPresent
        /// La liste a atteint `maxCount`.
        case listFull
    }

    public private(set) var places: [SavedPlace]
    /// Prochain numéro d’ordre pour un identifiant généré.
    public private(set) var nextSerial: Int

    // MARK: - Construction

    /// Une liste vide : le cas d’un nouvel utilisateur.
    public init() {
        self.places = []
        self.nextSerial = 1
    }

    /// Nil si les invariants ne sont pas respectés.
    public init?(places: [SavedPlace], nextSerial: Int = 1) {
        guard Self.isValid(places) else { return nil }
        self.init(validPlaces: places, nextSerial: nextSerial)
    }

    private init(validPlaces: [SavedPlace], nextSerial: Int) {
        self.places = validPlaces
        let used = validPlaces.compactMap { Self.serial(inID: $0.id) }.max() ?? 0
        self.nextSerial = max(nextSerial, used + 1, 1)
    }

    private static func isValid(_ places: [SavedPlace]) -> Bool {
        places.count <= maxCount && Set(places.map(\.id)).count == places.count
    }

    // MARK: - Identifiants

    /// Identifiant d’un lieu : « place » et un numéro d’ordre sur deux chiffres au moins.
    static func generatedID(serial: Int) -> String {
        serial < 10 ? "place0\(serial)" : "place\(serial)"
    }

    /// Le numéro d’ordre contenu dans un identifiant généré, sinon nil.
    static func serial(inID id: String) -> Int? {
        guard id.hasPrefix("place") else { return nil }
        return Int(id.dropFirst(5))
    }

    // MARK: - Lecture

    public var count: Int { places.count }
    public var isEmpty: Bool { places.isEmpty }
    public var canAdd: Bool { places.count < Self.maxCount }

    public func index(of id: String) -> Int? { places.firstIndex { $0.id == id } }
    public func entry(id: String) -> SavedPlace? { index(of: id).map { places[$0] } }

    /// Le premier lieu mémorisé qui est le même que celui-ci (nom ignoré, tolérance de `isSamePlace`).
    /// Sert à marquer le bouton du lieu affiché et à refuser un doublon.
    public func entry(matching record: PlaceRecord) -> SavedPlace? {
        places.first { $0.place.isSamePlace(as: record) }
    }

    /// Les lieux dans l’ordre d’affichage : alphabétique selon la langue (casse et accents ignorés, nombres
    /// comparés comme des nombres : « Lieu 2 » avant « Lieu 10 »). À nom égal, l’ordre d’ajout.
    /// L’ordre enregistré (`places`) reste celui de l’ajout : il ne dépend pas de la langue.
    public func sortedPlaces(locale: Locale = .current) -> [SavedPlace] {
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive, .numeric]
        return places.enumerated().sorted { first, second in
            let order = first.element.name.compare(second.element.name, options: options, range: nil, locale: locale)
            return order == .orderedSame ? first.offset < second.offset : order == .orderedAscending
        }.map { $0.element }
    }

    // MARK: - Ajout

    /// La raison pour laquelle ce lieu ne pourrait pas être ajouté, ou nil s’il le peut.
    public func refusal(adding record: PlaceRecord) -> AddRefusal? {
        let normalized = record.normalized()
        guard normalized.isValid else { return .invalidPlace }
        guard normalized.name != nil else { return .missingName }
        guard entry(matching: normalized) == nil else { return .alreadyPresent }
        guard canAdd else { return .listFull }
        return nil
    }

    /// Ajoute un lieu à la fin, avec un nouvel identifiant. Nil s’il est refusé (voir `refusal(adding:)`).
    @discardableResult
    public mutating func add(_ record: PlaceRecord) -> SavedPlace? {
        guard refusal(adding: record) == nil,
              let saved = SavedPlace(id: allocateID(), place: record) else { return nil }
        places.append(saved)
        return saved
    }

    // MARK: - Modification

    /// Supprime un lieu. Refusé pour un identifiant inconnu.
    @discardableResult
    public mutating func remove(id: String) -> Bool {
        guard let position = index(of: id) else { return false }
        places.remove(at: position)
        return true
    }

    /// Renomme un lieu. Refusé pour un nom vide (le nom est obligatoire) et pour un identifiant inconnu.
    @discardableResult
    public mutating func rename(id: String, to name: String?) -> Bool {
        guard let position = index(of: id), let renamed = places[position].renamed(to: name) else { return false }
        places[position] = renamed
        return true
    }

    /// Prochain identifiant libre ; le compteur avance et ne recule jamais.
    private mutating func allocateID() -> String {
        var serial = nextSerial
        while places.contains(where: { $0.id == Self.generatedID(serial: serial) }) {
            serial += 1
        }
        nextSerial = serial + 1
        return Self.generatedID(serial: serial)
    }

    // MARK: - Codable (JSON, numéro de schéma)

    private enum CodingKeys: String, CodingKey {
        case schema, nextSerial, places
    }

    /// Un lieu illisible n’empêche pas de lire les autres.
    private struct Lossy<Wrapped: Decodable>: Decodable {
        let value: Wrapped?
        init(from decoder: Decoder) throws {
            value = try? Wrapped(from: decoder)
        }
    }

    /// Lecture tolérante : les champs absents prennent leur défaut, les lieux illisibles (invalides ou sans
    /// nom) ou aux identifiants en double sont écartés, et la liste est tronquée au plafond.
    /// Seule une structure qui n’est pas un objet JSON fait échouer la lecture.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decoded = try container.decodeIfPresent([Lossy<SavedPlace>].self, forKey: .places) ?? []
        let serial = try container.decodeIfPresent(Int.self, forKey: .nextSerial) ?? 1
        self = Self.repaired(places: decoded.compactMap(\.value), nextSerial: serial)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.schemaVersion, forKey: .schema)
        try container.encode(nextSerial, forKey: .nextSerial)
        try container.encode(places, forKey: .places)
    }

    static func repaired(places: [SavedPlace], nextSerial: Int) -> PlaceList {
        var seen = Set<String>()
        var kept = places.filter { seen.insert($0.id).inserted }
        if kept.count > maxCount { kept = Array(kept.prefix(maxCount)) }
        return PlaceList(validPlaces: kept, nextSerial: nextSerial)
    }
}
