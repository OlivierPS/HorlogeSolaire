//
//  DialLayoutTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 23.12.2026.
//


//
//  DialLayoutTests.swift
//  SolarCore
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct DialLayoutTests {
    private func resolved(_ dial: TimeType, _ layout: DialLayout) -> ZeroPosition {
        ClockInput(instant: Date(timeIntervalSince1970: 0), longitudeDeg: 0, latitudeDeg: 51,
                   timeZone: .gmt, timeType: dial, layout: layout).resolvedZeroPosition
    }

    @Test func zeroPositionIsAChoiceOnlyWhereItMakesSense() {
        for dial in [TimeType.trueSolar, .meanSolar, .legal] {
            #expect(dial.allowsZeroPositionChoice(cycleHours: .twelve) == false, "\(dial) 12 h")
            #expect(dial.allowsZeroPositionChoice(cycleHours: .twentyFour), "\(dial) 24 h")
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
        for dial in [TimeType.trueSolar, .meanSolar, .legal] {
            #expect(dial.allowsTwoHandsChoice(cycleHours: .twentyFour), "\(dial) 24 h")
            #expect(dial.allowsTwoHandsChoice(cycleHours: .twelve) == false, "\(dial) 12 h")
        }
        #expect(TimeType.latin.allowsTwoHandsChoice(cycleHours: .twentyFour) == false)
        #expect(TimeType.latin.allowsTwoHandsChoice(cycleHours: .twelve) == false)
    }
}
