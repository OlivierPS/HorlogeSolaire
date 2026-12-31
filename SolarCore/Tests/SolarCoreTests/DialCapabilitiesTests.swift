//
//  DialCapabilitiesTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct DialCapabilitiesTests {

    @Test func aDesignSupportsEverythingByDefaultButHasNoNightVariant() {
        let capabilities = DialCapabilities()
        for type in TimeType.allCases {
            for cycle in CycleHours.allCases {
                #expect(capabilities.supports(type, cycleHours: cycle), "\(type), \(cycle)")
            }
        }
        #expect(!capabilities.hasNightVariant)
    }

    @Test func supportRequiresBothTheTimeTypeAndTheCycle() {
        let capabilities = DialCapabilities(timeTypes: [.latin], cycles: [.twelve])
        #expect(capabilities.supports(.latin, cycleHours: .twelve))
        #expect(!capabilities.supports(.latin, cycleHours: .twentyFour), "tour non supporté")
        #expect(!capabilities.supports(.legal, cycleHours: .twelve), "type d’heure non supporté")
        #expect(!capabilities.supports(.legal, cycleHours: .twentyFour))
    }

    @Test func aDesignWithoutAnyTimeTypeSupportsNothing() {
        let capabilities = DialCapabilities(timeTypes: [])
        for type in TimeType.allCases {
            #expect(!capabilities.supports(type, cycleHours: .twelve), "\(type)")
        }
    }

    @Test func theNightVariantIsDeclaredNotInferred() {
        let day = DialCapabilities(hasNightVariant: false)
        let night = DialCapabilities(hasNightVariant: true)
        #expect(!day.hasNightVariant)
        #expect(night.hasNightVariant)
        #expect(day != night)
    }

    @Test func aDesignHasASecondHandAndDateWindowsByDefault() {
        let capabilities = DialCapabilities()
        #expect(capabilities.hasSecondHand)
        #expect(capabilities.hasDateWindows)
    }

    @Test func secondHandAndDateWindowsAreDeclaredIndependently() {
        let bare = DialCapabilities(hasSecondHand: false, hasDateWindows: false)
        #expect(!bare.hasSecondHand)
        #expect(!bare.hasDateWindows)
        #expect(bare != DialCapabilities())
        #expect(DialCapabilities(hasSecondHand: false) != DialCapabilities(hasDateWindows: false))
    }

    @Test func declarationsWithTheSameContentAreEqual() {
        #expect(DialCapabilities(timeTypes: [.legal]) == DialCapabilities(timeTypes: [.legal]))
        #expect(DialCapabilities(timeTypes: [.legal]) != DialCapabilities(timeTypes: [.latin]))
        #expect(DialCapabilities(cycles: [.twelve]) != DialCapabilities())
    }
}
