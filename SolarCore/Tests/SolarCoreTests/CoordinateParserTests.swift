//
//  CoordinateParserTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct CoordinateParserTests {
    private func lat(_ s: String) -> Double? { CoordinateParser.parse(s, axis: .latitude) }
    private func lon(_ s: String) -> Double? { CoordinateParser.parse(s, axis: .longitude) }

    private func approx(_ value: Double?, _ expected: Double) -> Bool {
        guard let value else { return false }
        return abs(value - expected) < 1e-9
    }

    @Test func decimalDegrees() {
        #expect(approx(lat("51.5"), 51.5))
        #expect(approx(lat("51,5"), 51.5))
        #expect(approx(lat("-33.8688"), -33.8688))
        #expect(approx(lat("\u{2212}33.8688"), -33.8688))
        #expect(approx(lon(" 151.2093 "), 151.2093))
    }

    @Test func degreesMinutesSeconds() {
        #expect(approx(lat("51°30′ N"), 51.5))
        #expect(approx(lat("51°30'N"), 51.5))
        #expect(approx(lon("151°13′ E"), 151.0 + 13.0 / 60))
        #expect(approx(lat("51 28 12"), 51.0 + 28.0 / 60 + 12.0 / 3600))
        #expect(approx(lat("51°28′12″ N"), 51.0 + 28.0 / 60 + 12.0 / 3600))
    }

    @Test func cardinalLetters() {
        #expect(approx(lat("S 33.87"), -33.87))
        #expect(approx(lat("33.87 s"), -33.87))
        #expect(approx(lon("74°00′ W"), -74))
        #expect(approx(lon("E 151.2"), 151.2))
    }

    @Test func letterMustMatchAxis() {
        #expect(lat("51.5 E") == nil)
        #expect(lon("151.2 N") == nil)
        #expect(lat("-51.5 S") == nil)
    }

    @Test func outOfRangeAndGarbageAreRejected() {
        #expect(lat("91") == nil)
        #expect(lon("181") == nil)
        #expect(lat("51°75′") == nil)
        #expect(lat("") == nil)
        #expect(lat("abc") == nil)
        #expect(lat("51.5.7") == nil)
        #expect(lat("1°2′3″4") == nil)
    }

    @Test func parsesWhatTheAppDisplays() {
        let text = CoordinateFormat.degreesMinutes(51.5, positive: "N", negative: "S")
        #expect(approx(lat(text), 51.5))
        let west = CoordinateFormat.degreesMinutes(-74.006, positive: "E", negative: "W")
        #expect(approx(lon(west), -74))
    }
}
