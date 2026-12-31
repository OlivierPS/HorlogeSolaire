//
//  NoonMetricsTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
@testable import HorlogeSolaire

/// Garde-fous du réglage à l’œil : si une valeur de `NoonMetrics.standard` fait toucher les aiguilles au bord, chevaucher le
/// point et l’anneau, ou sortir le symbole du disque, un de ces tests échoue et dit lequel.
@MainActor
struct NoonMetricsTests {
    private let m = NoonMetrics.standard

    private var sets: [(name: String, pair: NoonMetrics.HandPair)] {
        [("regular", m.regularHands), ("long", m.longHands)]
    }

    @Test func handsStayShortOfTheRing() {
        let innerEdge = m.ringRadius - m.ringWidth / 2
        for (name, pair) in sets {
            #expect(pair.minute.length < innerEdge - 4, "\(name): la grande aiguille touche l’anneau ou le bord")
            #expect(pair.hour.length < pair.minute.length, "\(name): la petite aiguille dépasse la grande")
        }
    }

    @Test func longHandsAreLongerThanRegularHands() {
        #expect(m.longHands.hour.length > m.regularHands.hour.length)
        #expect(m.longHands.minute.length > m.regularHands.minute.length)
    }

    @Test func thePivotIsNarrowerThanTheHourShoulder() {
        for (name, pair) in sets {
            #expect(m.pivotRadius < pair.hour.shoulderHalfWidth, "\(name): le pivot cache l’épaule")
            #expect(m.pinRadius < m.pivotRadius)
        }
    }

    @Test func theRingClearsTheDot() {
        let dotTop = -m.dotCenterY + m.dotRadius
        let ringInner = m.ringRadius - m.ringWidth / 2
        #expect(ringInner > dotTop + 4, "l’anneau touche le point de midi")
    }

    @Test func theSymbolStaysInsideTheFace() {
        #expect(m.symbolY + 12 < m.faceRadius, "le symbole sort du disque")
        #expect(m.symbolY + 12 < m.ringRadius - m.ringWidth / 2, "le symbole touche l’anneau")
    }

    @Test func theBezelSurroundsTheFaceWithinTheDial() {
        let inner = m.bezelSteps.map { $0.radius - $0.width / 2 }.min() ?? 0
        let outer = m.bezelSteps.map { $0.radius + $0.width / 2 }.max() ?? 0
        #expect(inner >= m.faceRadius, "la lunette empiète sur le disque")
        #expect(outer <= 200, "la lunette sort du repère de 400")
    }

    @Test func theNightHandBrightnessIsSane() {
        #expect(m.nightHandBrightness > 0.2 && m.nightHandBrightness <= 1.5, "luminosité de nuit hors limites")
    }

    @Test func theExportedSourceCarriesTheValues() {
        let source = m.swiftSource
        #expect(source.hasPrefix("    static let standard = NoonMetrics("))
        #expect(source.contains("pivotRadius: \(String(format: "%g", m.pivotRadius))"))
        #expect(source.contains("ringRadius: \(String(format: "%g", m.ringRadius))"))
        #expect(source.contains("symbolY: \(String(format: "%g", m.symbolY))"))
        #expect(source.contains("length: \(String(format: "%g", m.longHands.minute.length))"))
    }
}
