//
//  SavedPlace.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation

/// Un lieu mémorisé : un lieu valide et nommé, sous un identifiant opaque et stable.
/// Le nom est obligatoire (il sert d’étiquette au bouton) ; la Home location n’en est pas un.
public struct SavedPlace: Sendable, Equatable, Codable, Identifiable {
    /// Identifiant stable (`place01`, etc.), jamais réutilisé par `PlaceList`.
    public let id: String
    /// Le lieu, normalisé (nom sans espaces superflus).
    public private(set) var place: PlaceRecord

    /// Nil si l’identifiant est vide, si le lieu est invalide ou s’il n’a pas de nom.
    public init?(id: String, place: PlaceRecord) {
        let normalized = place.normalized()
        guard !id.isEmpty, normalized.isValid, normalized.name != nil else { return nil }
        self.id = id
        self.place = normalized
    }

    /// Le nom du lieu (jamais vide).
    public var name: String { place.name ?? "" }

    /// Le même lieu mémorisé sous un autre nom. Nil si le nouveau nom est vide.
    public func renamed(to newName: String?) -> SavedPlace? {
        var record = place
        record.name = newName
        return SavedPlace(id: id, place: record)
    }

    // MARK: - Codable

    private enum CodingKeys: String, CodingKey {
        case id, place
    }

    /// Un lieu invalide ou sans nom, ou un identifiant vide, fait échouer la lecture de cette entrée
    /// (la liste l’écarte, voir `PlaceList`).
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decode(String.self, forKey: .id)
        let record = try container.decode(PlaceRecord.self, forKey: .place)
        guard let saved = SavedPlace(id: id, place: record) else {
            throw DecodingError.dataCorruptedError(forKey: .place, in: container,
                                                   debugDescription: "Invalid or unnamed place")
        }
        self = saved
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(place, forKey: .place)
    }
}
