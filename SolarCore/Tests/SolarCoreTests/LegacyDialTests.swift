//
//  LegacyDialTests.swift
//  SolarCore
//

import Testing
@testable import SolarCore

@Suite struct LegacyDialTests {
    @Test func zeroPositionOfEachLegacyIdentifier() {
        #expect(LegacyDial.zeroPosition(forLatinRawValue: "latinIndexZeroBottom") == .bottom)
        #expect(LegacyDial.zeroPosition(forLatinRawValue: "latinTwoHandsZeroBottom") == .bottom)
        #expect(LegacyDial.zeroPosition(forLatinRawValue: "latinIndexZeroTop") == .top)
        #expect(LegacyDial.zeroPosition(forLatinRawValue: "latinTwoHandsZeroTop") == .top)
        #expect(LegacyDial.zeroPosition(forLatinRawValue: "trueSolar") == nil)
        #expect(LegacyDial.zeroPosition(forLatinRawValue: "latin") == nil)
    }

    @Test func displayedLatinDialWins() {
        let zero = LegacyDial.latinZeroPosition(displayed: "latinTwoHandsZeroTop", disabled: [])
        #expect(zero == .top)
    }

    @Test func firstActiveLegacyDialOtherwise() {
        let disabled: Set<String> = ["latinIndexZeroBottom", "latinTwoHandsZeroBottom"]
        #expect(LegacyDial.latinZeroPosition(displayed: "trueSolar", disabled: disabled) == .top)
        #expect(LegacyDial.latinZeroPosition(displayed: nil, disabled: []) == .bottom)
        #expect(LegacyDial.latinZeroPosition(displayed: nil,
                                             disabled: Set(LegacyDial.latinRawValues)) == .bottom)
    }

    @Test func latinIsDisabledOnlyIfAllFourAre() {
        #expect(LegacyDial.latinIsDisabled([]) == false)
        #expect(LegacyDial.latinIsDisabled(["latinIndexZeroBottom", "legal"]) == false)
        #expect(LegacyDial.latinIsDisabled(Set(LegacyDial.latinRawValues)))
    }
}
