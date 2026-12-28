//
//  SkyConditionTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyConditionTests {
    private func collapsed(_ items: [SkyCondition]) -> [SkyCondition] {
        items.reduce(into: []) { result, item in
            if result.last != item { result.append(item) }
        }
    }

    /// Conditions successives, échantillonnées toutes les 5 minutes sur un jour civil.
    private func sequence(longitude: Double, latitude: Double?, zoneID: String,
                          year: Int, month: Int, day: Int) -> [SkyCondition] {
        let timeZone = TimeZone(identifier: zoneID)!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let start = calendar.date(from: DateComponents(year: year, month: month, day: day))!
        var result: [SkyCondition] = []
        for step in 0..<288 {
            let instant = start.addingTimeInterval(Double(step) * 300)
            let input = ClockInput(instant: instant, longitudeDeg: longitude, latitudeDeg: latitude,
                                   timeZone: timeZone, timeType: .trueSolar)
            let state = ClockCalculator.state(for: input)
            if let condition = SkyConditionCalculator.condition(for: state, input: input) {
                result.append(condition)
            }
        }
        return result
    }

    @Test func zoneMappingFollowsDirection() {
        let morning: [(SkyZone, SkyCondition)] = [
            (.night, .night), (.astro, .astronomicalDawn), (.naut, .nauticalDawn),
            (.civil, .civilDawn), (.gold, .goldenHourMorning), (.day, .day)
        ]
        let evening: [(SkyZone, SkyCondition)] = [
            (.night, .night), (.astro, .astronomicalDusk), (.naut, .nauticalDusk),
            (.civil, .civilDusk), (.gold, .goldenHourEvening), (.day, .day)
        ]
        for (zone, expected) in morning {
            #expect(SkyConditionCalculator.condition(zone: zone, isMorning: true) == expected)
        }
        for (zone, expected) in evening {
            #expect(SkyConditionCalculator.condition(zone: zone, isMorning: false) == expected)
        }
    }

    @Test func winterDayAtGreenwichGoesThroughAllPhases() {
        let result = collapsed(sequence(longitude: 0, latitude: 51.47722, zoneID: "Europe/London",
                                        year: 2026, month: 12, day: 13))
        #expect(result == [.night, .astronomicalDawn, .nauticalDawn, .civilDawn, .goldenHourMorning,
                           .day, .goldenHourEvening, .civilDusk, .nauticalDusk, .astronomicalDusk, .night])
    }

    @Test func polarNightSkipsGoldenHourAndDay() {
        let result = collapsed(sequence(longitude: 18.96, latitude: 69.65, zoneID: "Europe/Oslo",
                                        year: 2026, month: 12, day: 21))
        #expect(!result.contains(.day))
        #expect(!result.contains(.goldenHourMorning))
        #expect(!result.contains(.goldenHourEvening))
        #expect(result.contains(.civilDawn))
        #expect(result.contains(.civilDusk))
    }

    @Test func noLatitudeGivesNoCondition() {
        let result = sequence(longitude: 0, latitude: nil, zoneID: "Europe/London",
                              year: 2026, month: 12, day: 13)
        #expect(result.isEmpty)
    }
}
