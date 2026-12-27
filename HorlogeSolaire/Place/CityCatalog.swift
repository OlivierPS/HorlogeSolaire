//
//  CityCatalog.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import SolarCore

/// Base de villes embarquée (cities.json), chargée une seule fois, hors du thread principal.
enum CityCatalog {
    private static let index: Task<CityIndex?, Never> = Task.detached(priority: .userInitiated) {
        guard let url = Bundle.main.url(forResource: "cities", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let cities = try? JSONDecoder().decode([City].self, from: data) else { return nil }
        return CityIndex(cities: cities)
    }

    static func load() async -> CityIndex? {
        await index.value
    }
}
