//
//  PlaceStore.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import SolarCore

/// Enregistrement des cinq mémoires de lieux dans UserDefaults.
enum PlaceStore {
    private static let memoryKey = "place.memory"
    private static let legacyKey = "clock.settings"

    /// Lieu de départ au premier lancement : Greenwich, sans demander la localisation.
    static var defaultPlace: PlaceRecord { .greenwich }

    static func load() -> PlaceMemory {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: memoryKey),
           let memory = try? JSONDecoder().decode(PlaceMemory.self, from: data) {
            return memory
        }
        if let data = defaults.data(forKey: legacyKey),
           let legacy = try? JSONDecoder().decode(LegacySettings.self, from: data) {
            let record = PlaceRecord(name: legacy.place.name, latitudeDeg: legacy.place.latitudeDeg,
                                     longitudeDeg: legacy.place.longitudeDeg,
                                     timeZoneIdentifier: legacy.timeZoneIdentifier).normalized()
            if record.isValid {
                let memory = PlaceMemory(main: record)
                save(memory)
                return memory
            }
        }
        return PlaceMemory(main: defaultPlace)
    }

    static func save(_ memory: PlaceMemory) {
        guard let data = try? JSONEncoder().encode(memory) else { return }
        UserDefaults.standard.set(data, forKey: memoryKey)
    }

    /// Ancien format (un seul lieu), lu une fois pour migrer.
    private struct LegacySettings: Decodable {
        struct LegacyPlace: Decodable {
            var name: String?
            var latitudeDeg: Double?
            var longitudeDeg: Double
        }
        var place: LegacyPlace
        var timeZoneIdentifier: String
    }
}
