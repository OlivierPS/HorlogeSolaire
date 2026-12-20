//
//  LatinHourNameTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct LatinHourNameTests {
    @Test func completeNameIsKept() {
        let hour = LatinHour(index: 3, name: "Hora tertia noctis", period: .noctis, lengthMin: 77)
        #expect(hour.fullName == "Hora tertia noctis")
    }

    @Test func missingPeriodIsAppended() {
        let hour = LatinHour(index: 3, name: "Hora tertia", period: .noctis, lengthMin: 77)
        #expect(hour.fullName == "Hora tertia noctis")
    }

    @Test func numberOnlyGetsHoraAndPeriod() {
        let hour = LatinHour(index: 6, name: "sexta", period: .diei, lengthMin: 45)
        #expect(hour.fullName == "Hora sexta diei")
    }
}
