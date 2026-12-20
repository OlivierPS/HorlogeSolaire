//
//  OKLCH.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

public struct SRGBColor: Sendable, Equatable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

public struct OKLCHValue: Sendable, Equatable {
    public let lightness: Double
    public let chroma: Double
    public let hue: Double
}

public enum OKLCH {
    private typealias Triple = (r: Double, g: Double, b: Double)

    /// OKLCH (hue en degrés) vers sRGB gamma 0...1. Hors gamut : la chroma est réduite.
    public static func srgb(lightness: Double, chroma: Double, hue: Double) -> SRGBColor {
        if lightness <= 0 { return SRGBColor(red: 0, green: 0, blue: 0) }
        if lightness >= 1 { return SRGBColor(red: 1, green: 1, blue: 1) }
        let c = max(0, chroma)
        let direct = linear(lightness, c, hue)
        if isInGamut(direct) { return encode(direct) }
        var low = 0.0
        var high = c
        for _ in 0..<40 {
            let mid = (low + high) / 2
            if isInGamut(linear(lightness, mid, hue)) { low = mid } else { high = mid }
        }
        return encode(linear(lightness, low, hue))
    }

    /// sRGB gamma 0...1 vers OKLCH.
    public static func fromSRGB(red: Double, green: Double, blue: Double) -> OKLCHValue {
        let r = decode(red), g = decode(green), b = decode(blue)
        let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
        let m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        let lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
        let a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
        let bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        let chroma = (a * a + bb * bb).squareRoot()
        let hue = chroma < 1e-7 ? 0 : floorMod(atan2(bb, a) * 180 / .pi, 360)
        return OKLCHValue(lightness: lightness, chroma: chroma, hue: hue)
    }

    private static func linear(_ lightness: Double, _ chroma: Double, _ hue: Double) -> Triple {
        let h = hue * .pi / 180
        let a = chroma * cos(h)
        let b = chroma * sin(h)
        let l = pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3)
        let m = pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3)
        let s = pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3)
        return (
            4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
        )
    }

    private static func isInGamut(_ c: Triple) -> Bool {
        let range = -1e-6...(1 + 1e-6)
        return range.contains(c.r) && range.contains(c.g) && range.contains(c.b)
    }

    private static func encode(_ c: Triple) -> SRGBColor {
        SRGBColor(red: gamma(c.r), green: gamma(c.g), blue: gamma(c.b))
    }

    private static func gamma(_ x: Double) -> Double {
        let v = min(1, max(0, x))
        return v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055
    }

    private static func decode(_ x: Double) -> Double {
        x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
    }
}
