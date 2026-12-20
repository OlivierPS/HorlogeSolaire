//
//  PlaceDraft.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import Foundation
import SolarCore

/// Lieu de travail en cours de saisie : les quatre champs du panneau Place.
struct PlaceDraft: Equatable {
    var name = ""
    var latitudeText = ""
    var longitudeText = ""
    var timeZoneID = TimeZone.current.identifier

    /// Lieu valide correspondant à la saisie, ou nil.
    var record: PlaceRecord? {
        PlaceRecord.make(name: name, latitudeText: latitudeText, longitudeText: longitudeText,
                         timeZoneIdentifier: timeZoneID)
    }

    /// Identifie les coordonnées saisies (pour savoir si un résultat de recherche est périmé).
    var coordinateKey: String { latitudeText + "|" + longitudeText }

    mutating func fill(_ record: PlaceRecord) {
        name = record.name ?? ""
        latitudeText = record.latitudeDeg.map(Self.decimal) ?? ""
        longitudeText = Self.decimal(record.longitudeDeg)
        timeZoneID = record.timeZoneIdentifier
    }

    /// Degrés décimaux, 5 décimales au plus, sans zéros inutiles.
    nonisolated static func decimal(_ value: Double) -> String {
        var text = String(format: "%.5f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text == "-0" ? "0" : text
    }
}
