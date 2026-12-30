//
//  PlaceMemory.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//

import Foundation

/// Les lieux enregistrés : la Home location (`main`, obligatoire, jamais vide) et la liste des lieux
/// mémorisés (`places`, de 0 à `PlaceList.maxCount`). Seule la Home location se change par `setHome`.
///
/// Le JSON garde la clé `main` pour la Home location. Un ancien enregistrement à cinq mémoires
/// (`main`, `second`… `fifth`) se lit donc : la Home location est reprise, les autres mémoires sont ignorées.
public struct PlaceMemory: Equatable, Codable, Sendable {
    /// Version du format enregistré (voir `encode(to:)`).
    public static let schemaVersion = 2

    public private(set) var main: PlaceRecord
    public private(set) var places: PlaceList

    public init(main: PlaceRecord, places: PlaceList = PlaceList()) {
        self.main = main
        self.places = places
    }

    // MARK: - Home location

    /// Remplace la Home location. Refuse (et renvoie false) un lieu invalide.
    @discardableResult
    public mutating func setHome(_ record: PlaceRecord) -> Bool {
        let record = record.normalized()
        guard record.isValid else { return false }
        main = record
        return true
    }

    // MARK: - Lieux mémorisés

    /// La raison pour laquelle ce lieu ne pourrait pas être mémorisé, ou nil s’il le peut.
    /// Un lieu qui est la Home location (même lieu, nom ignoré) est déjà là : `.alreadyPresent`.
    public func refusal(adding record: PlaceRecord) -> PlaceList.AddRefusal? {
        let normalized = record.normalized()
        if normalized.isValid, normalized.name != nil, main.isSamePlace(as: normalized) {
            return .alreadyPresent
        }
        return places.refusal(adding: record)
    }

    /// Mémorise un lieu (voir `refusal(adding:)`). Nil s’il est refusé.
    @discardableResult
    public mutating func add(_ record: PlaceRecord) -> SavedPlace? {
        guard refusal(adding: record) == nil else { return nil }
        return places.add(record)
    }

    @discardableResult
    public mutating func remove(id: String) -> Bool { places.remove(id: id) }

    @discardableResult
    public mutating func move(id: String, to newIndex: Int) -> Bool { places.move(id: id, to: newIndex) }

    @discardableResult
    public mutating func rename(id: String, to name: String?) -> Bool { places.rename(id: id, to: name) }

    // MARK: - Codable

    private enum CodingKeys: String, CodingKey {
        case schema, main, places
    }

    /// Une Home location absente ou invalide fait échouer la lecture (l’app repart de Greenwich).
    /// Les lieux mémorisés absents donnent une liste vide ; la liste se répare elle-même (`PlaceList`).
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let home = try container.decode(PlaceRecord.self, forKey: .main).normalized()
        guard home.isValid else {
            throw DecodingError.dataCorruptedError(forKey: .main, in: container,
                                                   debugDescription: "Invalid home location")
        }
        let list = try container.decodeIfPresent(PlaceList.self, forKey: .places) ?? PlaceList()
        self.init(main: home, places: list)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.schemaVersion, forKey: .schema)
        try container.encode(main, forKey: .main)
        try container.encode(places, forKey: .places)
    }
}
