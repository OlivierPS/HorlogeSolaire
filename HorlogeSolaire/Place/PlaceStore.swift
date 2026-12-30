//
//  PlaceStore.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import SolarCore

/// Enregistrement des lieux (Home location et lieux mémorisés) dans UserDefaults.
enum PlaceStore {
    private static let memoryKey = "place.memory"

    /// Lieu de départ au premier lancement : Greenwich, sans demander la localisation.
    static var defaultPlace: PlaceRecord { .greenwich }

    /// Les lieux enregistrés ; à défaut (ou si l’enregistrement est illisible), Greenwich et aucun lieu mémorisé.
    static func load() -> PlaceMemory {
        if let data = UserDefaults.standard.data(forKey: memoryKey),
           let memory = try? JSONDecoder().decode(PlaceMemory.self, from: data) {
            return memory
        }
        return PlaceMemory(main: defaultPlace)
    }

    static func save(_ memory: PlaceMemory) {
        guard let data = try? JSONEncoder().encode(memory) else { return }
        UserDefaults.standard.set(data, forKey: memoryKey)
    }
}
