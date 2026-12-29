//
//  DayEventsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct DayEventsTests {

    private let greenwich = PlaceRecord.greenwich
    private let lausanne = PlaceRecord(name: "Lausanne", latitudeDeg: 46.52, longitudeDeg: 6.63,
                                       timeZoneIdentifier: "Europe/Zurich")
    private let kolkata = PlaceRecord(name: "Kolkata", latitudeDeg: 22.57, longitudeDeg: 88.36,
                                      timeZoneIdentifier: "Asia/Kolkata")
    private let tromso = PlaceRecord(name: "Tromsø", latitudeDeg: 69.65, longitudeDeg: 18.96,
                                     timeZoneIdentifier: "Europe/Oslo")

    @Test func greenwichAtTheDecemberSolstice() throws {
        let events = try #require(DayEvents.make(year: 2026, month: 12, day: 21, place: greenwich))
        let sunrise = try #require(events.sunriseMinutes)
        let sunset = try #require(events.sunsetMinutes)
        #expect(abs(sunrise - 484) <= 3, "lever vers 08:04")
        #expect(abs(sunset - 953) <= 3, "coucher vers 15:53")
        #expect(abs(events.solarNoonMinutes - 718) <= 3, "midi solaire vers 11:58 (équation du temps +2 min)")
        #expect(abs(events.solarMidnightMinutes - 1438) <= 3, "minuit solaire vers 23:58, dans la même journée")
    }

    @Test func sunriseAndSunsetAreSymmetricAboutSolarNoon() throws {
        for (month, day) in [(6, 21), (12, 21)] {
            let events = try #require(DayEvents.make(year: 2026, month: month, day: day, place: lausanne))
            let sunrise = try #require(events.sunriseMinutes)
            let sunset = try #require(events.sunsetMinutes)
            #expect(abs((sunrise + sunset) - 2 * events.solarNoonMinutes) <= 2)
            #expect(sunrise < events.solarNoonMinutes && events.solarNoonMinutes < sunset)
        }
    }

    @Test func daylightSavingTimeIsTakenIntoAccount() throws {
        let summer = try #require(DayEvents.make(year: 2026, month: 6, day: 21, place: lausanne))
        let winter = try #require(DayEvents.make(year: 2026, month: 12, day: 21, place: lausanne))
        #expect(abs(summer.solarNoonMinutes - 815) <= 3, "midi solaire vers 13:35 en heure d’été")
        #expect(abs(winter.solarNoonMinutes - 752) <= 3, "midi solaire vers 12:32 en heure d’hiver")
        #expect(abs(summer.solarMidnightMinutes - 95) <= 3, "minuit solaire vers 01:35")
    }

    @Test func aPlaceEastOfItsTimeZoneMeridianHasSolarMidnightBeforeMidnight() throws {
        let events = try #require(DayEvents.make(year: 2026, month: 12, day: 21, place: kolkata))
        #expect(abs(events.solarNoonMinutes - 695) <= 3, "midi solaire vers 11:35")
        #expect(abs(events.solarMidnightMinutes - 1415) <= 3, "minuit solaire vers 23:35, le même jour")
    }

    @Test func noSunriseOrSunsetInPolarNightAndPolarDay() throws {
        for (month, day) in [(6, 21), (12, 21)] {
            let events = try #require(DayEvents.make(year: 2026, month: month, day: day, place: tromso))
            #expect(events.sunriseMinutes == nil)
            #expect(events.sunsetMinutes == nil)
            #expect((0..<1440).contains(events.solarNoonMinutes))
        }
    }

    @Test func aPlaceWithoutLatitudeHasNoSunriseButHasSolarNoon() throws {
        var place = greenwich
        place.latitudeDeg = nil
        let events = try #require(DayEvents.make(year: 2026, month: 12, day: 21, place: place))
        #expect(events.sunriseMinutes == nil)
        #expect(events.sunsetMinutes == nil)
        #expect(abs(events.solarNoonMinutes - 718) <= 3)
    }

    @Test func anInvalidPlaceGivesNothing() {
        let place = PlaceRecord(name: nil, latitudeDeg: 0, longitudeDeg: 0, timeZoneIdentifier: "Nowhere/Invalid")
        #expect(DayEvents.make(year: 2026, month: 12, day: 21, place: place) == nil)
    }
}
