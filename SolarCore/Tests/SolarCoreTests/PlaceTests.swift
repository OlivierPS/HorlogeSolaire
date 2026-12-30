//
//  PlaceTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct PlaceTests {
    private let bern = PlaceRecord(name: "Bern", latitudeDeg: 46.948, longitudeDeg: 7.4474,
                                   timeZoneIdentifier: "Europe/Zurich")
    private let sydney = PlaceRecord(name: "Sydney", latitudeDeg: -33.8688, longitudeDeg: 151.2093,
                                     timeZoneIdentifier: "Australia/Sydney")

    @Test func makeReadsDecimalAndDegreesMinutes() {
        let decimal = PlaceRecord.make(name: "A", latitudeText: "46.9", longitudeText: "7,4333",
                                       timeZoneIdentifier: "Europe/Zurich")
        #expect(decimal?.latitudeDeg == 46.9)
        #expect(decimal?.longitudeDeg == 7.4333)

        let dms = PlaceRecord.make(name: "A", latitudeText: "46°54′ N", longitudeText: "7°26′ E",
                                   timeZoneIdentifier: "Europe/Zurich")
        #expect(abs((dms?.latitudeDeg ?? 0) - 46.9) < 1e-9)
        #expect(abs((dms?.longitudeDeg ?? 0) - (7.0 + 26.0 / 60)) < 1e-9)
    }

    @Test func makeAllowsBlankLatitude() {
        let record = PlaceRecord.make(name: "", latitudeText: "  ", longitudeText: "7.4",
                                      timeZoneIdentifier: "Europe/Zurich")
        #expect(record != nil)
        #expect(record?.latitudeDeg == nil)
        #expect(record?.name == nil)
    }

    @Test func makeRejectsInvalidValues() {
        #expect(PlaceRecord.make(name: "", latitudeText: "95", longitudeText: "7.4",
                                 timeZoneIdentifier: "Europe/Zurich") == nil)
        #expect(PlaceRecord.make(name: "", latitudeText: "46.9", longitudeText: "",
                                 timeZoneIdentifier: "Europe/Zurich") == nil)
        #expect(PlaceRecord.make(name: "", latitudeText: "46.9", longitudeText: "200",
                                 timeZoneIdentifier: "Europe/Zurich") == nil)
        #expect(PlaceRecord.make(name: "", latitudeText: "46.9", longitudeText: "7.4",
                                 timeZoneIdentifier: "Nowhere/Land") == nil)
    }

    @Test func namesAreTrimmed() {
        let record = PlaceRecord.make(name: "  Bern \n", latitudeText: "46.9", longitudeText: "7.4",
                                      timeZoneIdentifier: "Europe/Zurich")
        #expect(record?.name == "Bern")
    }

    @Test func greenwichPresetIsValid() {
        let greenwich = PlaceRecord.greenwich
        #expect(greenwich.isValid)
        #expect(greenwich.longitudeDeg == 0)
        #expect(greenwich.timeZoneIdentifier == "Europe/London")
    }
}
