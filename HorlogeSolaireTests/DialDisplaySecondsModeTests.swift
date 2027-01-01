//
//  DialDisplaySecondsModeTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 02.01.2027.
//

import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialDisplaySecondsModeTests {

    @Test func theModeReadsTheTwoBits() {
        #expect(DialDisplay([]).secondsMode == .off)
        #expect(DialDisplay([.secondsNumeric]).secondsMode == .numeric)
        #expect(DialDisplay([.secondHand]).secondsMode == .hand)
        #expect(DialDisplay([.secondHand, .secondsNumeric]).secondsMode == .hand, "la trotteuse l’emporte")
    }

    @Test func settingTheModeKeepsTheTwoBitsExclusive() {
        var options: DialDisplay = [.place, .secondHand]
        options.secondsMode = .numeric
        #expect(options.contains(.secondsNumeric) && !options.contains(.secondHand))
        options.secondsMode = .hand
        #expect(options.contains(.secondHand) && !options.contains(.secondsNumeric))
        options.secondsMode = .off
        #expect(!options.contains(.secondHand) && !options.contains(.secondsNumeric))
    }

    @Test func settingTheModeLeavesTheOtherOptionsAlone() {
        var options: DialDisplay = [.place, .legalTime, .weekday, .readoutSeconds]
        options.dateLine = .weekdayDayMonth
        let before = options
        options.secondsMode = .numeric
        options.secondsMode = .off
        #expect(options == before)
    }

    @Test func theNewBitIsOffByDefaultForEveryTimeType() {
        for type in TimeType.allCases {
            #expect(!DialDisplay.firstLaunch(for: type).contains(.secondsNumeric), "\(type)")
        }
    }

    @Test func onlySextantShowsNumericSeconds() {
        for design in DialDesignCatalog.designs {
            #expect(design.capabilities.hasNumericSeconds == design.id.hasPrefix("sextant"), "\(design.id)")
        }
    }
}
