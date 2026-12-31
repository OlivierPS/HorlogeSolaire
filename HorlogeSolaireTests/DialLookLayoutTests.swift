//
//  DialLookLayoutTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 24.12.2026.
//


import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialLookLayoutTests {

    private func look(cycle: CycleHours, zero: ZeroPosition = .bottom, twoHands: Bool = false) -> DialLook {
        DialLook(handStyle: .dauphine,
                 dialBackground: PrefDefault.dialBackground,
                 dayNight: PrefDefault.dayNight,
                 cycleHours: cycle,
                 zeroPosition: zero,
                 twoHands: twoHands)
    }

    /// En 12 h, le zéro n’est un choix que pour le latin ; jamais de deuxième aiguille de minutes.
    @Test(arguments: TimeType.allCases)
    func twelveHourLayout(timeType: TimeType) {
        let layout = look(cycle: .twelve, zero: .top, twoHands: true).layout(for: timeType)
        let expectedZero: ZeroPosition? = timeType == .latin ? .top : nil
        #expect(layout.cycleHours == .twelve)
        #expect(layout.zeroPosition == expectedZero)
        #expect(layout.minuteHand == false)
    }

    /// En 24 h, le zéro est un choix pour les solaires et le légal, pas pour le latin ;
    /// les deux aiguilles sont un choix pour les mêmes cadrans.
    @Test(arguments: TimeType.allCases)
    func twentyFourHourLayout(timeType: TimeType) {
        let layout = look(cycle: .twentyFour, zero: .top, twoHands: true).layout(for: timeType)
        let expectedZero: ZeroPosition? = timeType == .latin ? nil : .top
        #expect(layout.cycleHours == .twentyFour)
        #expect(layout.zeroPosition == expectedZero)
        #expect(layout.minuteHand == (timeType != .latin))
    }

    @Test(arguments: TimeType.allCases)
    func twoHandsOffMeansNoMinuteHand(timeType: TimeType) {
        let layout = look(cycle: .twentyFour, twoHands: false).layout(for: timeType)
        #expect(layout.minuteHand == false)
    }
}
