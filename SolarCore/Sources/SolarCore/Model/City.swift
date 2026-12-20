//
//  City.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

/// Une ville de la base GeoNames (cities15000). Clés JSON courtes pour alléger le fichier.
public struct City: Codable, Equatable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    public let countryCode: String
    public let latitudeDeg: Double
    public let longitudeDeg: Double
    public let timeZoneIdentifier: String
    public let population: Int
    public let alternateNames: [String]

    enum CodingKeys: String, CodingKey {
        case id = "i"
        case name = "n"
        case countryCode = "c"
        case latitudeDeg = "la"
        case longitudeDeg = "lo"
        case timeZoneIdentifier = "tz"
        case population = "p"
        case alternateNames = "a"
    }

    public init(id: Int, name: String, countryCode: String, latitudeDeg: Double, longitudeDeg: Double,
                timeZoneIdentifier: String, population: Int, alternateNames: [String] = []) {
        self.id = id
        self.name = name
        self.countryCode = countryCode
        self.latitudeDeg = latitudeDeg
        self.longitudeDeg = longitudeDeg
        self.timeZoneIdentifier = timeZoneIdentifier
        self.population = population
        self.alternateNames = alternateNames
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        countryCode = try container.decode(String.self, forKey: .countryCode)
        latitudeDeg = try container.decode(Double.self, forKey: .latitudeDeg)
        longitudeDeg = try container.decode(Double.self, forKey: .longitudeDeg)
        timeZoneIdentifier = try container.decode(String.self, forKey: .timeZoneIdentifier)
        population = try container.decode(Int.self, forKey: .population)
        alternateNames = try container.decodeIfPresent([String].self, forKey: .alternateNames) ?? []
    }

    /// La ville sous forme de lieu complet, prête à remplir le lieu de travail.
    public var placeRecord: PlaceRecord {
        PlaceRecord(name: name, latitudeDeg: latitudeDeg, longitudeDeg: longitudeDeg,
                    timeZoneIdentifier: timeZoneIdentifier)
    }
}
