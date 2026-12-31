//
//  DialLayoutTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 23.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct DialLayoutTests {
    private func resolved(_ timeType: TimeType, _ layout: DialLayout) -> ZeroPosition {
        ClockInput(instant: Date(timeIntervalSince1970: 0), longitudeDeg: 0, latitudeDeg: 51,
                   timeZone: .gmt, timeType: timeType, layout: layout).resolvedZeroPosition
    }

    @Test func zeroPositionIsAChoiceOnlyWhereItMakesSense() {
        for timeType in [TimeType.trueSolar, .meanSolar, .legal] {
            #expect(timeType.allowsZeroPositionChoice(cycleHours: .twelve) == false, "\(timeType) 12 h")
            #expect(timeType.allowsZeroPositionChoice(cycleHours: .twentyFour), "\(timeType) 24 h")
        }
        #expect(TimeType.latin.allowsZeroPositionChoice(cycleHours: .twelve))
        #expect(TimeType.latin.allowsZeroPositionChoice(cycleHours: .twentyFour) == false)
    }

    @Test func defaultsReproduceTheOriginalDials() {
        #expect(resolved(.trueSolar, DialLayout()) == .top)
        #expect(resolved(.latin, DialLayout()) == .bottom)
        #expect(resolved(.trueSolar, DialLayout(cycleHours: .twentyFour)) == .bottom)
        #expect(resolved(.latin, DialLayout(cycleHours: .twentyFour)) == .left)
    }

    @Test func chosenZeroIsHonouredWhereAllowed() {
        #expect(resolved(.latin, DialLayout(zeroPosition: .top)) == .top)
        #expect(resolved(.meanSolar, DialLayout(cycleHours: .twentyFour, zeroPosition: .top)) == .top)
        #expect(resolved(.latin, DialLayout(cycleHours: .twentyFour, zeroPosition: .top)) == .left)
    }
    @Test func twoHandsIsAChoiceOnlyOnSolarTwentyFourHourDials() {
        for timeType in [TimeType.trueSolar, .meanSolar, .legal] {
            #expect(timeType.allowsTwoHandsChoice(cycleHours: .twentyFour), "\(timeType) 24 h")
            #expect(timeType.allowsTwoHandsChoice(cycleHours: .twelve) == false, "\(timeType) 12 h")
        }
        #expect(TimeType.latin.allowsTwoHandsChoice(cycleHours: .twentyFour) == false)
        #expect(TimeType.latin.allowsTwoHandsChoice(cycleHours: .twelve) == false)
    }
}
