//
//  SecondHandShapeTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 02.01.2027.
//

import SwiftUI
import Testing
@testable import HorlogeSolaire

@MainActor
struct SecondHandShapeTests {

    @Test func classicAndNoonKeepTheStandardShape() {
        for id in ["classic00", "classic01", "noon00", "noonglass00"] {
            #expect(DialDesignCatalog.design(id: id).secondHandShape(variant: .day) == .standard, "\(id)")
        }
    }

    @Test func sextantHasItsOwnFineShapeWithoutCounterweight() {
        for id in ["sextantsteel00", "sextantgold00"] {
            let shape = DialDesignCatalog.design(id: id).secondHandShape(variant: .day)
            #expect(shape != .standard, "\(id)")
            #expect(shape.counterweightRadius == 0, "\(id)")
            #expect(shape.width == 1, "\(id)")
        }
    }
}
