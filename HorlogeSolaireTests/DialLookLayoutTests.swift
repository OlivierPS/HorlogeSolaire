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
                 ringMode: .near,
                 showGoldenHour: true,
                 cycleHours: cycle,
                 zeroPosition: zero,
                 twoHands: twoHands)
    }

    /// En 12 h, le zéro n’est un choix que pour le latin ; jamais de deuxième aiguille de minutes.
    @Test(arguments: DialKind.allCases)
    func twelveHourLayout(dial: DialKind) {
        let layout = look(cycle: .twelve, zero: .top, twoHands: true).layout(for: dial)
        let expectedZero: ZeroPosition? = dial == .latin ? .top : nil
        #expect(layout.cycleHours == .twelve)
        #expect(layout.zeroPosition == expectedZero)
        #expect(layout.minuteHand == false)
    }

    /// En 24 h, le zéro est un choix pour les solaires et le légal, pas pour le latin ;
    /// les deux aiguilles sont un choix pour les mêmes cadrans.
    @Test(arguments: DialKind.allCases)
    func twentyFourHourLayout(dial: DialKind) {
        let layout = look(cycle: .twentyFour, zero: .top, twoHands: true).layout(for: dial)
        let expectedZero: ZeroPosition? = dial == .latin ? nil : .top
        #expect(layout.cycleHours == .twentyFour)
        #expect(layout.zeroPosition == expectedZero)
        #expect(layout.minuteHand == (dial != .latin))
    }

    @Test(arguments: DialKind.allCases)
    func twoHandsOffMeansNoMinuteHand(dial: DialKind) {
        let layout = look(cycle: .twentyFour, twoHands: false).layout(for: dial)
        #expect(layout.minuteHand == false)
    }
}
