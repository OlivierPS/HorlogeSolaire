//
//  CityIndex.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

/// Ville la plus proche d'un point, avec la distance qui les sépare.
public struct NearestCity: Equatable, Sendable {
    public let city: City
    public let distanceKm: Double
}

/// Recherche de villes par nom (insensible aux accents, à la casse et aux traits d'union)
/// et par proximité.
public struct CityIndex: Sendable {
    private struct Entry: Sendable {
        let city: City
        let name: String
        let alternates: [String]
    }

    private let entries: [Entry]

    public var count: Int { entries.count }

    public init(cities: [City]) {
        entries = cities.map {
            Entry(city: $0, name: CityIndex.fold($0.name), alternates: $0.alternateNames.map(CityIndex.fold))
        }
    }

    /// Texte normalisé : sans accents ni majuscules, traits d'union et apostrophes remplacés par des espaces.
    public static func fold(_ text: String) -> String {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        let spaced = folded.map { $0 == "-" || $0 == "'" || $0 == "\u{2019}" ? " " : $0 }
        return String(spaced).split(separator: " ").joined(separator: " ")
    }

    /// Villes correspondant à la requête : nom exact, nom alternatif exact, début de nom,
    /// début de nom alternatif, puis nom contenant la requête. À rang égal, la plus peuplée d'abord.
    public func search(_ query: String, limit: Int = 50) -> [City] {
        let needle = CityIndex.fold(query)
        guard !needle.isEmpty else { return [] }
        var hits: [(rank: Int, population: Int, city: City)] = []
        for entry in entries {
            guard let rank = rank(of: entry, for: needle) else { continue }
            hits.append((rank, entry.city.population, entry.city))
        }
        hits.sort { ($0.rank, -$0.population) < ($1.rank, -$1.population) }
        return hits.prefix(limit).map(\.city)
    }

    /// Ville de la base la plus proche des coordonnées données (nil si la base est vide).
    public func nearest(latitudeDeg: Double, longitudeDeg: Double) -> NearestCity? {
        var best: NearestCity?
        for entry in entries {
            let distance = GeoDistance.kilometers(
                fromLatitudeDeg: latitudeDeg, longitudeDeg: longitudeDeg,
                toLatitudeDeg: entry.city.latitudeDeg, longitudeDeg: entry.city.longitudeDeg)
            if let current = best, current.distanceKm <= distance { continue }
            best = NearestCity(city: entry.city, distanceKm: distance)
        }
        return best
    }

    private func rank(of entry: Entry, for needle: String) -> Int? {
        if entry.name == needle { return 0 }
        if entry.alternates.contains(needle) { return 1 }
        if entry.name.hasPrefix(needle) { return 2 }
        if entry.alternates.contains(where: { $0.hasPrefix(needle) }) { return 3 }
        if entry.name.contains(needle) { return 4 }
        return nil
    }
}
