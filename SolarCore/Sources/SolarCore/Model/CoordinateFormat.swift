//
//  CoordinateFormat.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

/// Affichage de coordonnées géographiques en degrés et minutes, par exemple « 51°29′ N · 0°00′ E ».
public enum CoordinateFormat {
    /// Arrondit à la minute d'arc la plus proche et reporte le dépassement (59,6′ → degré suivant).
    public static func degreesMinutes(_ value: Double, positive: String, negative: String) -> String {
        let totalMinutes = Int((abs(value) * 60).rounded())
        let degrees = totalMinutes / 60
        let minutes = totalMinutes % 60
        let hemisphere = (value < 0 && totalMinutes != 0) ? negative : positive
        return String(format: "%d°%02d′ %@", degrees, minutes, hemisphere)
    }

    public static func latitudeLongitude(latitudeDeg: Double?, longitudeDeg: Double) -> String {
        let longitude = degreesMinutes(longitudeDeg, positive: "E", negative: "W")
        guard let latitudeDeg else { return longitude }
        let latitude = degreesMinutes(latitudeDeg, positive: "N", negative: "S")
        return "\(latitude) · \(longitude)"
    }
}
