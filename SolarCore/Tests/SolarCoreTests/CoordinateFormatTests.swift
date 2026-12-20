//
//  CoordinateFormatTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct CoordinateFormatTests {
    @Test func greenwich() {
        #expect(CoordinateFormat.latitudeLongitude(latitudeDeg: 51.47722, longitudeDeg: 0)
                == "51°29′ N · 0°00′ E")
    }

    @Test func southernAndEasternHemispheres() {
        #expect(CoordinateFormat.latitudeLongitude(latitudeDeg: -33.8688, longitudeDeg: 151.2093)
                == "33°52′ S · 151°13′ E")
    }

    @Test func westernHemisphere() {
        #expect(CoordinateFormat.latitudeLongitude(latitudeDeg: 40.7128, longitudeDeg: -74.006)
                == "40°43′ N · 74°00′ W")
    }

    @Test func minutesRoundingCarriesToNextDegree() {
        #expect(CoordinateFormat.degreesMinutes(46.9999, positive: "N", negative: "S") == "47°00′ N")
    }

    @Test func missingLatitudeShowsLongitudeOnly() {
        #expect(CoordinateFormat.latitudeLongitude(latitudeDeg: nil, longitudeDeg: 151.2093)
                == "151°13′ E")
    }
}
