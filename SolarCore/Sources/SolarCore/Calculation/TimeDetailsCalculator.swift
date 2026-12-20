//
//  TimeDetailsCalculator.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

public enum TimeDetailsCalculator {
    public static func details(for state: ClockState, input: ClockInput) -> TimeDetails {
        // Le petit epsilon évite qu'un bruit de calcul (46 799,999…) fasse perdre une seconde.
        let civil = Int((floorMod(state.meanSeconds - state.meanMinusCivilSec, 86_400) + 1e-6)
            .rounded(.down))
        let meanMinusCivil = Int(state.meanMinusCivilSec.rounded())
        let equation = Int((state.eotMinutes * 60).rounded())
        let trueMinusCivil = meanMinusCivil + equation
        let trueSolar = wrap(civil + trueMinusCivil, 86_400)

        let reference: TimeReference
        if input.usesLegalTime {
            reference = .civil
        } else if input.style == .solar && input.solarMode == .meanTime {
            reference = .meanSolar
        } else {
            reference = .trueSolar
        }

        let isLatin = state.effectiveStyle != .solar
        let shiftMin = isLatin
            ? 0
            : (floorMod(state.trueSeconds - state.shownSeconds + 43_200, 86_400) - 43_200) / 60

        let sun: SunSchedule
        if let dayLength = state.dayLength {
            switch dayLength {
            case .noSunrise:
                sun = .noSunrise
            case .polarDay:
                sun = .polarDay
            case .regular:
                let h0 = state.h0
                let rise = wrap(Int((720 - 4 * h0 - shiftMin).rounded()), 1440)
                let set = wrap(Int((720 + 4 * h0 - shiftMin).rounded()), 1440)
                sun = .regular(sunriseMin: rise, sunsetMin: set,
                               lengthMin: wrap(set - rise, 1440),
                               latinDayMin: Int((8 * h0 / 12).rounded()),
                               latinNightMin: Int(((1440 - 8 * h0) / 12).rounded()))
            }
        } else {
            sun = .unknown
        }

        return TimeDetails(civilSeconds: civil, meanMinusCivilSeconds: meanMinusCivil,
                           equationOfTimeSeconds: equation, trueMinusCivilSeconds: trueMinusCivil,
                           trueSolarSeconds: trueSolar, altitudeDeg: state.altitudeDeg,
                           reference: reference, sun: sun)
    }

    private static func wrap(_ value: Int, _ modulus: Int) -> Int {
        ((value % modulus) + modulus) % modulus
    }
}
