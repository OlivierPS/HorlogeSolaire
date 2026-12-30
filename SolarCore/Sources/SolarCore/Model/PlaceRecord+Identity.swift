//
//  PlaceRecord+Identity.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation

extension PlaceRecord {
    /// Distance (incluse), en kilomètres, en dessous de laquelle deux lieux comptent pour le même :
    /// environ la troisième décimale d’une latitude (0,001° vaut 111 m). Ce n’est pas le seuil de
    /// `NearestCity.exactDistanceKm` (5 km), qui décide si une ville tient lieu du lieu.
    public static let samePlaceToleranceKm = 0.1

    /// Vrai si les deux lieux sont le même, au sens de l’utilisateur : même fuseau et distance d’au plus
    /// `samePlaceToleranceKm` (haversine, antiméridien compris). Le nom est ignoré, à la différence de `==`.
    ///
    /// Sans latitude (horloge sans ciel), les deux lieux doivent être sans latitude et la distance se mesure
    /// sur l’équateur, où un degré de longitude est le plus long : la tolérance y est la plus stricte.
    /// Un lieu avec latitude et un lieu sans latitude sont différents.
    public func isSamePlace(as other: PlaceRecord) -> Bool {
        guard timeZoneIdentifier == other.timeZoneIdentifier else { return false }
        let distanceKm: Double
        switch (latitudeDeg, other.latitudeDeg) {
        case let (latitude?, otherLatitude?):
            distanceKm = GeoDistance.kilometers(fromLatitudeDeg: latitude, longitudeDeg: longitudeDeg,
                                                toLatitudeDeg: otherLatitude, longitudeDeg: other.longitudeDeg)
        case (nil, nil):
            distanceKm = GeoDistance.kilometers(fromLatitudeDeg: 0, longitudeDeg: longitudeDeg,
                                                toLatitudeDeg: 0, longitudeDeg: other.longitudeDeg)
        default:
            return false
        }
        return distanceKm <= Self.samePlaceToleranceKm
    }
}
