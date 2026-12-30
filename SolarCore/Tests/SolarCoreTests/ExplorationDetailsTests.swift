//
//  ExplorationDetailsTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct ExplorationDetailsTests {

    private let greenwich = PlaceRecord.greenwich
    private let tromso = PlaceRecord(name: "Tromsø", latitudeDeg: 69.65, longitudeDeg: 18.96,
                                     timeZoneIdentifier: "Europe/Oslo")

    /// Les valeurs du panneau pour un lieu, à midi légal d’un jour de 2026.
    private func exploration(_ place: PlaceRecord, month: Int, day: Int) throws -> (ExplorationDetails, DayEvents) {
        let zone = try #require(place.timeZone)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let noon = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12)))
        let input = ClockInput(instant: noon, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                               timeZone: zone, timeType: .legal)
        let state = ClockCalculator.state(for: input)
        let details = TimeDetailsCalculator.details(for: state, input: input)
        let events = try #require(DayEvents.make(year: 2026, month: month, day: day, place: place))
        return (ExplorationDetails.make(details: details, events: events), events)
    }

    @Test func greenwichAtTheDecemberSolstice() throws {
        let (result, events) = try exploration(greenwich, month: 12, day: 21)
        #expect(result.solarNoonMinutes == events.solarNoonMinutes)
        #expect(abs(result.trueMinusLegalSeconds - 115) <= 40, "équation du temps d’environ +2 min")
        guard case let .regular(sunrise, sunset, day, night, latinDay, latinNight) = result.daylight else {
            Issue.record("jour ordinaire attendu : \(result.daylight)")
            return
        }
        #expect(sunrise == events.sunriseMinutes)
        #expect(sunset == events.sunsetMinutes)
        #expect(abs(day - 469) <= 8, "jour d’environ 7 h 49")
        #expect(day + night == 1440)
        #expect(day == sunset - sunrise)
        #expect(latinDay > 0 && latinNight > latinDay, "heures latines plus courtes le jour en hiver")
    }

    @Test func theLatinHourDurationsAreTheOnesOfTheDetailsPanel() throws {
        let (result, _) = try exploration(greenwich, month: 6, day: 21)
        guard case let .regular(_, _, day, _, latinDay, latinNight) = result.daylight else {
            Issue.record("jour ordinaire attendu : \(result.daylight)")
            return
        }
        #expect(latinDay > latinNight, "heures latines plus longues le jour en été")
        #expect(abs(latinDay * 12 - day) <= 12, "douze heures latines de jour couvrent le jour")
    }

    @Test func polarNightAndPolarDay() throws {
        let winter = try exploration(tromso, month: 12, day: 21).0
        let summer = try exploration(tromso, month: 6, day: 21).0
        #expect(winter.daylight == .noSunrise)
        #expect(summer.daylight == .polarDay)
        #expect((0..<1440).contains(winter.solarNoonMinutes))
    }

    @Test func aPlaceWithoutLatitudeKeepsTheSolarNoon() throws {
        var place = greenwich
        place.latitudeDeg = nil
        let result = try exploration(place, month: 12, day: 21).0
        #expect(result.daylight == .unknown)
        #expect(result.altitudeDeg == nil)
        #expect(abs(result.solarNoonMinutes - 718) <= 3)
    }
}
