//
//  SextantMovementTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 02.01.2027.
//

import Testing
@testable import HorlogeSolaire

struct SextantMovementTests {

    private func near(_ value: Double, _ expected: Double) -> Bool {
        abs(value - expected) < 1e-6
    }

    @Test func theMinuteHandJumpsEveryThirtySeconds() {
        // 0,1° par seconde : 29 s = 2,9° (reste à 0°), 30 s = 3°, 59 s = 5,9° (reste à 3°), 60 s = 6°.
        #expect(near(SextantDesign.snapped(2.9, perSecond: 0.1, step: 30), 0))
        #expect(near(SextantDesign.snapped(3.0, perSecond: 0.1, step: 30), 3))
        #expect(near(SextantDesign.snapped(5.9, perSecond: 0.1, step: 30), 3))
        #expect(near(SextantDesign.snapped(6.0, perSecond: 0.1, step: 30), 6))
        #expect(near(SextantDesign.snapped(359.9, perSecond: 0.1, step: 30), 357))
    }

    @Test func theHourHandJumpsByAQuarterOfADegree() {
        // 1/120° par seconde : un pas de 30 s fait 0,25°.
        #expect(near(SextantDesign.snapped(0.24, perSecond: 1.0 / 120, step: 30), 0))
        #expect(near(SextantDesign.snapped(0.25, perSecond: 1.0 / 120, step: 30), 0.25))
        #expect(near(SextantDesign.snapped(90.4, perSecond: 1.0 / 120, step: 30), 90.25))
    }

    @Test func aStepOfOneSecondOrLessKeepsTheMovementContinuous() {
        for step in [0.0, 0.5, 1.0] {
            #expect(SextantDesign.snapped(2.9, perSecond: 0.1, step: step) == 2.9, "\(step)")
        }
    }

    @Test func theDefaultStepIsThirtySeconds() {
        #expect(SextantMetrics.standard.handStepSeconds == 30)
    }
}
