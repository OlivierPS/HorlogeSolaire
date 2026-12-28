//
//  NearestCityProximityTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct NearestCityProximityTests {

    private func match(cityLongitude: Double, distanceKm: Double) -> NearestCity {
        let city = City(id: 1, name: "Ville", countryCode: "CH", latitudeDeg: 46.9,
                        longitudeDeg: cityLongitude, timeZoneIdentifier: "Europe/Zurich", population: 1)
        return NearestCity(city: city, distanceKm: distanceKm)
    }

    @Test func theExactDistanceLimitIsIncluded() {
        #expect(match(cityLongitude: 7, distanceKm: 0).isExact)
        #expect(match(cityLongitude: 7, distanceKm: 5).isExact)
        #expect(!match(cityLongitude: 7, distanceKm: 5.001).isExact)
        #expect(!match(cityLongitude: 7, distanceKm: 412).isExact)
    }

    @Test func fourMinutesPerDegree() {
        let city = match(cityLongitude: 7, distanceKm: 0)
        #expect(city.solarMinutesDifference(longitudeDeg: 8) == 4)
        #expect(city.solarMinutesDifference(longitudeDeg: 7) == 0)
        #expect(city.solarMinutesDifference(longitudeDeg: 6.5) == 2, "dans les deux sens")
    }

    @Test func solarTimeDifferenceWrapsAroundTheAntimeridian() {
        let city = match(cityLongitude: 179.9, distanceKm: 20)
        let minutes = city.solarMinutesDifference(longitudeDeg: -179.9)
        #expect(abs(minutes - 0.8) < 1e-9)
    }
}
