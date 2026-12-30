//
//  PlaceIdentityTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct PlaceIdentityTests {

    private func makePlace(_ name: String? = "Lieu", latitude: Double? = 46.5, longitude: Double = 6.6,
                           timeZone: String = "Europe/Zurich") -> PlaceRecord {
        PlaceRecord(name: name, latitudeDeg: latitude, longitudeDeg: longitude, timeZoneIdentifier: timeZone)
    }

    @Test func theToleranceIsOneHundredMetres() {
        #expect(PlaceRecord.samePlaceToleranceKm == 0.1)
    }

    @Test func aPlaceIsTheSameAsItself() {
        #expect(makePlace().isSamePlace(as: makePlace()))
    }

    @Test func theNameIsIgnored() {
        #expect(makePlace("Lausanne").isSamePlace(as: makePlace("Chez moi")))
        #expect(makePlace("Lausanne").isSamePlace(as: makePlace(nil)))
        #expect(makePlace("Lausanne") != makePlace("Chez moi"), "== compare toujours le nom")
    }

    @Test func aLatitudeGapIsMeasuredInMetres() {
        #expect(makePlace().isSamePlace(as: makePlace(latitude: 46.5008)), "89 m")
        #expect(!makePlace().isSamePlace(as: makePlace(latitude: 46.5010)), "111 m")
    }

    @Test func aLongitudeGapDependsOnTheLatitude() {
        #expect(makePlace(latitude: 46.5, longitude: 6.6).isSamePlace(as: makePlace(latitude: 46.5, longitude: 6.6012)),
                "92 m à 46,5°")
        #expect(!makePlace(latitude: 0, longitude: 6.6).isSamePlace(as: makePlace(latitude: 0, longitude: 6.6012)),
                "133 m à l’équateur")
    }

    @Test func theAntimeridianIsCrossed() {
        #expect(makePlace(latitude: 0, longitude: 179.9999).isSamePlace(as: makePlace(latitude: 0, longitude: -179.9999)),
                "22 m")
        #expect(!makePlace(latitude: 0, longitude: 179.99).isSamePlace(as: makePlace(latitude: 0, longitude: -179.99)),
                "2,2 km")
    }

    @Test func aDifferentTimeZoneIsADifferentPlace() {
        #expect(!makePlace().isSamePlace(as: makePlace(timeZone: "Europe/Paris")))
    }

    @Test func withoutLatitudeBothMustLackIt() {
        #expect(makePlace(latitude: nil).isSamePlace(as: makePlace(latitude: nil)))
        #expect(makePlace(latitude: nil, longitude: 6.6).isSamePlace(as: makePlace(latitude: nil, longitude: 6.6008)),
                "89 m")
        #expect(!makePlace(latitude: nil, longitude: 6.6).isSamePlace(as: makePlace(latitude: nil, longitude: 6.6010)),
                "111 m")
        #expect(!makePlace(latitude: nil).isSamePlace(as: makePlace(latitude: 46.5)))
        #expect(!makePlace(latitude: 46.5).isSamePlace(as: makePlace(latitude: nil)))
    }

    @Test func theComparisonIsSymmetric() {
        let first = makePlace(latitude: 46.5)
        let second = makePlace(latitude: 46.5008)
        let third = makePlace(latitude: 46.51)
        #expect(first.isSamePlace(as: second) == second.isSamePlace(as: first))
        #expect(first.isSamePlace(as: third) == third.isSamePlace(as: first))
    }
}
