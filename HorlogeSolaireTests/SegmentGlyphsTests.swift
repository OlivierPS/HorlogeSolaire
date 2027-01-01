//
//  SegmentGlyphsTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 01.01.2027.
//

import CoreFoundation
import SwiftUI
import Testing
@testable import HorlogeSolaire

struct SegmentGlyphsTests {

    @Test func digitsTheSpaceAndTheLettersOfTheWeekdaysAreSupported() {
        // Jours en français (LU MA ME JE VE SA DI) et en anglais (MO TU WE TH FR SA SU).
        let days = "LUMAMEJEVESADI" + "MOTUWETHFRSASU"
        for character in "0123456789 " + days {
            #expect(SegmentGlyphs.supports(character), "\(character)")
        }
    }

    @Test func aCharacterOutsideTheSetIsNotSupported() {
        for character in ["Ñ", "é", "?", "Z"] as [Character] {
            #expect(!SegmentGlyphs.supports(character), "\(character)")
        }
    }

    @Test func anEightHasLitAndUnlitSegmentsAndASpaceHasNoLitOne() {
        let geometry = SegmentGeometry(height: 34, widthRatio: 0.647, thicknessRatio: 0.135, gapRatio: 0.026)
        #expect(!SegmentGlyphs.paths(for: "8", geometry: geometry).lit.isEmpty)
        #expect(!SegmentGlyphs.paths(for: "8", geometry: geometry).unlit.isEmpty)
        #expect(SegmentGlyphs.paths(for: " ", geometry: geometry).lit.isEmpty)
    }

    @Test func everySegmentHasAPolygonInsideTheCell() {
        let geometry = SegmentGeometry(height: 34, widthRatio: 0.647, thicknessRatio: 0.135, gapRatio: 0.026)
        for segment in SegmentGlyphs.Segment.allCases {
            let points = geometry.polygon(segment)
            #expect(points.count >= 4, "\(segment)")
            for point in points {
                #expect(point.x >= -0.0001 && point.x <= geometry.width + 0.0001, "\(segment)")
                #expect(point.y >= -0.0001 && point.y <= geometry.height + 0.0001, "\(segment)")
            }
        }
    }
}
