//
//  WeekdayFollowsDateTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 02.01.2027.
//

import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct WeekdayFollowsDateTests {

    @Test func onlySextantHasTheWeekdayFollowTheDate() {
        for design in DialDesignCatalog.designs {
            #expect(design.capabilities.weekdayFollowsDate == design.id.hasPrefix("sextant"), "\(design.id)")
        }
    }

    @Test func byDefaultTheWeekdayIsAnOption() {
        #expect(!DialCapabilities().weekdayFollowsDate)
        #expect(!DialCapabilities().hasNumericSeconds)
    }
}
