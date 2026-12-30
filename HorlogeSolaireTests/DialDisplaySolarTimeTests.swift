//
//  DialDisplaySolarTimeTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialDisplaySolarTimeTests {

    @Test func theSolarTimeBitIsTheFifteenthAndIndependent() {
        var options: DialDisplay = [.solarTime]
        options.dateLine = .weekdayDayMonthYear
        #expect(DialDisplay.solarTime.rawValue == 1 << 15)
        #expect(options.contains(.solarTime))
        #expect(!options.contains(.legalTime))
        #expect(!options.contains(.legalTimeSeconds))
        #expect(!options.contains(.readoutSeconds))
        #expect(options.dateLine == .weekdayDayMonthYear)
        options.dateLine = .off
        #expect(options == [.solarTime])
    }

    @Test func theSolarTimeIsOffByDefaultForEveryTimeType() {
        for timeType in TimeType.allCases {
            #expect(!DialDisplay.firstLaunch(for: timeType).contains(.solarTime))
        }
    }

    /// Le bit « Legal time » est allumé au premier lancement, y compris sous un cadran légal où il est ignoré :
    /// il ne doit jamais faire apparaître l’heure solaire.
    @Test func theLegalTimeDefaultDoesNotTurnTheSolarTimeOn() {
        let legal = DialDisplay.firstLaunch(for: .legal)
        #expect(legal.contains(.legalTime))
        #expect(!legal.contains(.solarTime))
    }
}
