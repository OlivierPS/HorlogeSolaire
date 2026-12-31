//
//  NoonDesignTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct NoonDesignTests {
    private let design = NoonDesign()

    @Test func theCatalogFindsItByItsStableIdentifier() {
        #expect(design.id == "noon00")
        #expect(DialDesignCatalog.design(id: "noon00").id == "noon00")
    }

    @Test func itSupportsEveryTimeTypeButLatinOnTwelveHoursOnly() {
        for type in TimeType.allCases {
            #expect(design.capabilities.supports(type, cycleHours: .twelve) == (type != .latin), "\(type)")
            #expect(!design.capabilities.supports(type, cycleHours: .twentyFour), "\(type)")
        }
    }

    @Test func itHasANightVariantButNoSecondHandNorDateWindows() {
        #expect(design.capabilities.hasNightVariant)
        #expect(!design.capabilities.hasSecondHand)
        #expect(!design.capabilities.hasDateWindows)
    }

    @Test func itOffersRegularThenLongHands() {
        #expect(design.handSets.map { $0.id } == ["regular", "long"])
        #expect(design.defaultHandsID == "regular")
        #expect(design.resolvedHandsID("long") == "long")
        #expect(design.resolvedHandsID("dauphine") == "regular", "un jeu d’un autre design se replie sur le défaut")
        #expect(design.resolvedHandsID(nil) == "regular")
    }

    @Test(arguments: [DayNightStyle.symbol, .background])
    func itRendersEveryHandSetByDayAndByNight(indicator: DayNightStyle) {
        let night = DialSnapshot.Fixture.instant.addingTimeInterval(12 * 3600)
        for handsID in [nil, "regular", "long"] {
            for instant in [DialSnapshot.Fixture.instant, night] {
                let image = DialSnapshot.render(timeType: .legal, instant: instant,
                                                designID: "noon00", handsID: handsID, dayNight: indicator)
                #expect(image != nil, "\(String(describing: handsID)), \(instant)")
            }
        }
    }
}
