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

    @Test func aCloseCityWithTheSameSolarTimeIsNearby() {
        let near = match(cityLongitude: 7.45, distanceKm: 4)
        #expect(near.proximity(longitudeDeg: 7.43) == .nearby)
        #expect(near.isNearby(longitudeDeg: 7.43))
    }

    @Test func theDistanceLimitIsIncluded() {
        #expect(match(cityLongitude: 10, distanceKm: 150).proximity(longitudeDeg: 10) == .nearby)
        #expect(match(cityLongitude: 10, distanceKm: 150.001).proximity(longitudeDeg: 10) == .tooFar(km: 150.001))
    }

    @Test func theSolarTimeLimitIsExcluded() {
        let city = match(cityLongitude: 10, distanceKm: 40)
        #expect(city.proximity(longitudeDeg: 10.49) == .nearby)
        #expect(city.proximity(longitudeDeg: 10.5) == .solarTimeDiffers(minutes: 2))
        #expect(city.proximity(longitudeDeg: 9.5) == .solarTimeDiffers(minutes: 2), "dans les deux sens")
        #expect(!city.isNearby(longitudeDeg: 12))
    }

    @Test func distanceWinsWhenBothLimitsFail() {
        let city = match(cityLongitude: 10, distanceKm: 412)
        #expect(city.proximity(longitudeDeg: 15) == .tooFar(km: 412))
    }

    @Test func solarTimeDifferenceWrapsAroundTheAntimeridian() {
        let city = match(cityLongitude: 179.9, distanceKm: 20)
        let minutes = city.solarMinutesDifference(longitudeDeg: -179.9)
        #expect(abs(minutes - 0.8) < 1e-9)
        #expect(city.proximity(longitudeDeg: -179.9) == .nearby)
    }

    @Test func fourMinutesPerDegree() {
        let city = match(cityLongitude: 7, distanceKm: 0)
        #expect(city.solarMinutesDifference(longitudeDeg: 8) == 4)
        #expect(city.solarMinutesDifference(longitudeDeg: 7) == 0)
    }
}
