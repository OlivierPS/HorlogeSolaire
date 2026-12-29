//
//  ZeroPositionChoicesTests.swift
//  SolarCoreTests
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Testing
import Foundation
@testable import SolarCore

struct ZeroPositionChoicesTests {

    /// Les trois valeurs que le sélecteur de Look peut écrire.
    private let writable: [ZeroPosition] = [.top, .bottom, .switching]

    private func calculationInput(_ type: TimeType, _ cycle: CycleHours, _ zero: ZeroPosition) -> ClockInput {
        ClockInput(instant: Date(timeIntervalSince1970: 1_750_000_000),
                   longitudeDeg: 6.63, latitudeDeg: 46.52,
                   timeZone: TimeZone(identifier: "Europe/Zurich")!,
                   timeType: type,
                   layout: DialLayout(cycleHours: cycle, zeroPosition: zero))
    }

    @Test func choicesAreEmptyWhereTheZeroIsImposed() {
        for type in TimeType.allCases {
            for cycle in CycleHours.allCases {
                let allowed = type.allowsZeroPositionChoice(cycleHours: cycle)
                #expect(type.zeroChoices(cycleHours: cycle).isEmpty == !allowed, "\(type) \(cycle)")
            }
        }
    }

    @Test func switchingIsOfferedOnlyToTheTwelveHourLatin() {
        #expect(TimeType.latin.zeroChoices(cycleHours: .twelve) == [.top, .bottom, .switching])
        #expect(TimeType.trueSolar.zeroChoices(cycleHours: .twentyFour) == [.top, .bottom])
        #expect(TimeType.legal.zeroChoices(cycleHours: .twentyFour) == [.top, .bottom])
        #expect(TimeType.latin.zeroChoices(cycleHours: .twentyFour).isEmpty)
        #expect(TimeType.legal.zeroChoices(cycleHours: .twelve).isEmpty)
    }

    @Test func theShownPositionIsAlwaysOneOfTheChoices() {
        for type in TimeType.allCases {
            for cycle in CycleHours.allCases {
                let choices = type.zeroChoices(cycleHours: cycle)
                guard !choices.isEmpty else { continue }
                for stored in ZeroPosition.allCases {
                    let shown = type.shownZeroPosition(stored: stored, cycleHours: cycle)
                    #expect(choices.contains(shown), "\(type) \(cycle) \(stored)")
                }
            }
        }
    }

    @Test func aStoredSwitchingFallsBackToBottomOnASolarDial() {
        #expect(TimeType.trueSolar.shownZeroPosition(stored: .switching, cycleHours: .twentyFour) == .bottom)
        #expect(TimeType.legal.shownZeroPosition(stored: .switching, cycleHours: .twentyFour) == .bottom)
        #expect(TimeType.latin.shownZeroPosition(stored: .switching, cycleHours: .twelve) == .switching)
    }

    @Test func theShownPositionIsWhatTheCalculationApplies() {
        for type in TimeType.allCases {
            for cycle in CycleHours.allCases {
                guard type.allowsZeroPositionChoice(cycleHours: cycle) else { continue }
                for stored in writable {
                    let shown = type.shownZeroPosition(stored: stored, cycleHours: cycle)
                    let applied = calculationInput(type, cycle, stored).resolvedZeroPosition
                    #expect(shown == applied, "\(type) \(cycle) \(stored)")
                }
            }
        }
    }
}
