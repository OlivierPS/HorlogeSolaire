//
//  SunEphemeris.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public enum SunEphemeris {
    public static let deltaTSeconds = 69.0

    public static func position(at date: Date) -> SunPosition {
        let rad = Double.pi / 180
        let ms = (date.timeIntervalSince1970 * 1000).rounded()
        let jde = ms / 86_400_000 + 2_440_587.5 + deltaTSeconds / 86_400
        let t = (jde - 2_451_545) / 36_525

        let l0 = floorMod(280.46646 + 36000.76983 * t + 0.0003032 * t * t, 360)
        let m = (357.52911 + 35999.05029 * t - 0.0001537 * t * t) * rad
        let c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(m)
            + (0.019993 - 0.000101 * t) * sin(2 * m)
            + 0.000289 * sin(3 * m)
        let omega = (125.04 - 1934.136 * t) * rad
        let lambdaDeg = floorMod(l0 + c - 0.00569 - 0.00478 * sin(omega), 360)
        let lambda = lambdaDeg * rad
        let eps = (23.4392911 - 0.0130042 * t - 1.64e-7 * t * t + 5.04e-7 * t * t * t
                   + 0.00256 * cos(omega)) * rad
        let raDeg = floorMod(atan2(cos(eps) * sin(lambda), cos(lambda)) / rad, 360)
        let decl = asin(sin(eps) * sin(lambda))
        let dpsi = -0.0047778 * sin(omega)
        let e = floorMod(l0 - 0.0057183 - raDeg + dpsi * cos(eps) + 180, 360) - 180

        return SunPosition(lambdaDeg: lambdaDeg, declRad: decl, eotMinutes: e * 4)
    }

    private static func floorMod(_ a: Double, _ n: Double) -> Double {
        (fmod(a, n) + n).truncatingRemainder(dividingBy: n)
    }
}
