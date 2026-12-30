//
//  DialDisplaySecondsTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialDisplaySecondsTests {

    @Test func theSecondsBitDoesNotOverlapTheDateLineBits() {
        var options: DialDisplay = [.readoutSeconds]
        options.dateLine = .dayMonthYear
        #expect(options.contains(.readoutSeconds))
        #expect(options.dateLine == .dayMonthYear)
        options.dateLine = .off
        #expect(options == [.readoutSeconds])
    }

    @Test func theSecondsAreOffByDefaultForEveryTimeType() {
        for timeType in TimeType.allCases {
            #expect(!DialDisplay.firstLaunch(for: timeType).contains(.readoutSeconds))
        }
    }
}
