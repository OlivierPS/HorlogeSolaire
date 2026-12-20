//
//  OKLCHTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct OKLCHTests {
    private func expectColor(_ c: SRGBColor, _ r: Double, _ g: Double, _ b: Double,
                             tolerance: Double = 2e-3) {
        #expect(abs(c.red - r) <= tolerance)
        #expect(abs(c.green - g) <= tolerance)
        #expect(abs(c.blue - b) <= tolerance)
    }

    @Test func blackWhiteAndGray() {
        expectColor(OKLCH.srgb(lightness: 0, chroma: 0.2, hue: 90), 0, 0, 0, tolerance: 0)
        expectColor(OKLCH.srgb(lightness: 1, chroma: 0.2, hue: 90), 1, 1, 1, tolerance: 0)
        expectColor(OKLCH.srgb(lightness: 1, chroma: 0, hue: 0), 1, 1, 1, tolerance: 0)
        let gray = 128.0 / 255
        expectColor(OKLCH.srgb(lightness: 0.5999, chroma: 0, hue: 0), gray, gray, gray)
    }

    @Test func srgbPrimaries() {
        expectColor(OKLCH.srgb(lightness: 0.62796, chroma: 0.25768, hue: 29.234), 1, 0, 0)
        expectColor(OKLCH.srgb(lightness: 0.86644, chroma: 0.29483, hue: 142.495), 0, 1, 0)
        expectColor(OKLCH.srgb(lightness: 0.45201, chroma: 0.31321, hue: 264.052), 0, 0, 1)
    }

    @Test func roundTripInsideGamut() {
        for (l, c, h) in [(0.6, 0.1, 200.0), (0.8, 0.05, 60.0), (0.35, 0.08, 310.0), (0.9, 0.02, 120.0)] {
            let rgb = OKLCH.srgb(lightness: l, chroma: c, hue: h)
            let back = OKLCH.fromSRGB(red: rgb.red, green: rgb.green, blue: rgb.blue)
            #expect(abs(back.lightness - l) <= 1e-5)
            #expect(abs(back.chroma - c) <= 1e-5)
            #expect(abs(floorMod(back.hue - h + 180, 360) - 180) <= 1e-3)
        }
    }

    @Test func chromaReductionKeepsLightnessAndHue() {
        let rgb = OKLCH.srgb(lightness: 0.7, chroma: 0.4, hue: 150)
        for v in [rgb.red, rgb.green, rgb.blue] { #expect((0...1).contains(v)) }
        let back = OKLCH.fromSRGB(red: rgb.red, green: rgb.green, blue: rgb.blue)
        #expect(abs(back.lightness - 0.7) <= 2e-3)
        #expect(abs(floorMod(back.hue - 150 + 180, 360) - 180) <= 0.5)
        #expect(back.chroma < 0.4)
        #expect(back.chroma > 0.1)
    }
}
