//
//  PlaceRecord.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

/// Un lieu complet : ce qu'il faut pour calculer l'heure solaire et l'heure légale.
public struct PlaceRecord: Equatable, Codable, Sendable {
    public var name: String?
    public var latitudeDeg: Double?
    public var longitudeDeg: Double
    public var timeZoneIdentifier: String

    public init(name: String?, latitudeDeg: Double?, longitudeDeg: Double, timeZoneIdentifier: String) {
        self.name = name
        self.latitudeDeg = latitudeDeg
        self.longitudeDeg = longitudeDeg
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    public var timeZone: TimeZone? {
        TimeZone(identifier: timeZoneIdentifier)
    }

    /// Valide si les coordonnées sont dans leurs limites et si le fuseau existe.
    public var isValid: Bool {
        guard longitudeDeg.isFinite, abs(longitudeDeg) <= 180, timeZone != nil else { return false }
        if let latitudeDeg {
            return latitudeDeg.isFinite && abs(latitudeDeg) <= 90
        }
        return true
    }

    /// Même lieu, avec un nom sans espaces superflus (nil si le nom est vide).
    public func normalized() -> PlaceRecord {
        var copy = self
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.name = (trimmed?.isEmpty ?? true) ? nil : trimmed
        return copy
    }

    /// Construit un lieu à partir des textes saisis. Nil si une valeur est invalide.
    /// Une latitude vide est permise (horloge sans ciel).
    public static func make(name: String, latitudeText: String, longitudeText: String,
                            timeZoneIdentifier: String) -> PlaceRecord? {
        guard let longitude = CoordinateParser.parse(longitudeText, axis: .longitude) else { return nil }
        let latitude: Double?
        if latitudeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            latitude = nil
        } else if let parsed = CoordinateParser.parse(latitudeText, axis: .latitude) {
            latitude = parsed
        } else {
            return nil
        }
        let record = PlaceRecord(name: name, latitudeDeg: latitude, longitudeDeg: longitude,
                                 timeZoneIdentifier: timeZoneIdentifier).normalized()
        return record.isValid ? record : nil
    }

    /// Observatoire royal de Greenwich : méridien historique, longitude 0.
    public static let greenwich = PlaceRecord(
        name: "Greenwich", latitudeDeg: 51.47722, longitudeDeg: 0, timeZoneIdentifier: "Europe/London")
}
