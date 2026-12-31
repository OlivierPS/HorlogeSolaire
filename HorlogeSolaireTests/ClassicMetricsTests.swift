//
//  ClassicMetricsTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import Testing
@testable import HorlogeSolaire

/// Les nombres du dessin de Classic : ceux du dessin d’origine, et des garde-fous géométriques pour les variantes.
@MainActor
struct ClassicMetricsTests {
    private let m = ClassicMetrics.standard

    private var indexes: [ClassicMetrics.Index] { [m.hour12, m.hour24, m.fiveMinute, m.half, m.minute] }
    private var hourIndexes: [ClassicMetrics.Index] { [m.hour12, m.hour24, m.fiveMinute] }

    @Test func theStandardValuesAreThoseOfTheOriginalDrawing() {
        #expect(m.bezelRadius == 192 && m.rimRadius == 190 && m.rimWidth == 2 && m.faceRadius == 184)
        #expect(m.ruleOuterRadius == 180 && m.ruleInnerRadius == 166 && m.ruleWidth == 0.8)
        #expect(!m.showsRulesOn24Hour)
        #expect(m.ringRadius == 173 && m.ringWidth == 12)
        #expect(m.tickOuterRadius == 178)
        #expect(m.hour12 == ClassicMetrics.Index(innerRadius: 148, width: 4))
        #expect(m.hour24 == ClassicMetrics.Index(innerRadius: 148, width: 2.5))
        #expect(m.fiveMinute == ClassicMetrics.Index(innerRadius: 148, width: 3))
        #expect(m.half == ClassicMetrics.Index(innerRadius: 161, width: 1.2))
        #expect(m.minute == ClassicMetrics.Index(innerRadius: 168, width: 1.2))
        #expect(m.oneHandNumerals == .everyThreeHours && m.twoHandsNumerals == .none)
        #expect(m.dateWindow == CGRect(x: 100, y: -13, width: 40, height: 26))
        #expect(m.weekdayWindow == CGRect(x: 50, y: -13, width: 46, height: 26))
        #expect(m.symbolY == 92 && m.pivotRadius == 8 && m.pinRadius == 3)
    }

    @Test func everyIndexGoesFromTheOuterRadiusTowardTheCenter() {
        for index in indexes {
            #expect(index.innerRadius > 0 && index.innerRadius < m.tickOuterRadius, "\(index)")
            #expect(index.width > 0, "\(index)")
        }
    }

    @Test func theCirclesAreNestedFromTheIndexesToTheBezel() {
        #expect(m.ruleInnerRadius < m.tickOuterRadius)
        #expect(m.tickOuterRadius < m.ruleOuterRadius)
        #expect(m.ruleOuterRadius < m.faceRadius)
        #expect(m.faceRadius < m.rimRadius)
        #expect(m.rimRadius < m.bezelRadius)
    }

    @Test func theSkyRingStaysBetweenTheRules() {
        #expect(m.ringRadius - m.ringWidth / 2 >= m.ruleInnerRadius)
        #expect(m.ringRadius + m.ringWidth / 2 <= m.ruleOuterRadius)
    }

    @Test func theNumeralsStayInsideTheHourIndexes() {
        let innermost = hourIndexes.map { $0.innerRadius }.min() ?? 0
        for radius in [m.numeralRadius12, m.numeralRadius24, m.hourNumeralRadius] {
            #expect(radius < innermost, "\(radius)")
        }
    }

    @Test func theDateWindowsStayBetweenThePivotAndTheIndexes() {
        let innermost = hourIndexes.map { $0.innerRadius }.min() ?? 0
        #expect(m.weekdayWindow.minX > m.pivotRadius)
        #expect(m.weekdayWindow.maxX < m.dateWindow.minX)
        #expect(m.dateWindow.maxX < innermost)
    }

    @Test func theSymbolStaysBetweenThePivotAndTheNumerals() {
        #expect(m.symbolY - 12 > m.pivotRadius)
        #expect(m.symbolY + 12 < min(m.numeralRadius12, m.hourNumeralRadius))
    }

    @Test func thePinIsSmallerThanThePivot() {
        #expect(m.pinRadius > 0 && m.pinRadius < m.pivotRadius)
    }

    @Test func aClassicDesignDrawsWithItsOwnMetrics() {
        var thick = ClassicMetrics.standard
        thick.minute.width = 2
        let design = ClassicDesign(style: .light, metrics: thick)
        #expect(design.metrics.minute.width == 2)
        #expect(ClassicDesign(style: .light).metrics == .standard)
    }
}
