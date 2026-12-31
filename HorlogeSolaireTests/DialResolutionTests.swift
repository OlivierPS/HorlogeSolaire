//
//  DialResolutionTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Testing
import SolarCore
@testable import HorlogeSolaire

/// Ce que montre un slot d’après ses choix enregistrés.
@MainActor
struct DialResolutionTests {

    private func resolve(_ id: String, _ type: TimeType, _ cycle: CycleHours) -> DialResolution {
        DialDesignCatalog.resolve(designID: id, timeType: type, cycleHours: cycle)
    }

    @Test func aSupportedChoiceIsShownAsIs() {
        #expect(resolve("classic00", .trueSolar, .twentyFour) == DialResolution(designID: "classic00", cycleHours: .twentyFour))
        #expect(resolve("classiclatin01", .latin, .twelve) == DialResolution(designID: "classiclatin01", cycleHours: .twelve))
        #expect(resolve("noon00", .legal, .twelve) == DialResolution(designID: "noon00", cycleHours: .twelve))
    }

    @Test func aDesignThatDrawsOnly12HoursShows12HoursWhateverWasStored() {
        #expect(resolve("noon00", .trueSolar, .twentyFour) == DialResolution(designID: "noon00", cycleHours: .twelve))
        #expect(resolve("noon00", .legal, .twentyFour) == DialResolution(designID: "noon00", cycleHours: .twelve))
    }

    @Test func aDesignThatCannotShowTheTypeGivesWayToADesignOfTheSameToneAndKeepsTheStoredCycle() {
        #expect(resolve("noon00", .latin, .twentyFour) == DialResolution(designID: "classiclatin01", cycleHours: .twentyFour))
        #expect(resolve("noon00", .latin, .twelve) == DialResolution(designID: "classiclatin01", cycleHours: .twelve))
        #expect(resolve("classic01", .latin, .twelve) == DialResolution(designID: "classiclatin01", cycleHours: .twelve))
        #expect(resolve("classiclatin01", .legal, .twentyFour) == DialResolution(designID: "classic01", cycleHours: .twentyFour))
    }

    @Test func anUnknownDesignShowsTheDefaultDesign() {
        #expect(resolve("futur99", .legal, .twentyFour) == DialResolution(designID: "classic00", cycleHours: .twentyFour))
        #expect(resolve("futur99", .latin, .twelve) == DialResolution(designID: "classiclatin00", cycleHours: .twelve))
    }

    @Test func whatIsShownIsAlwaysDrawableAndStable() {
        for design in DialDesignCatalog.designs {
            for type in TimeType.allCases {
                for cycle in CycleHours.allCases {
                    let shown = resolve(design.id, type, cycle)
                    let capabilities = DialDesignCatalog.design(id: shown.designID).capabilities
                    #expect(capabilities.supports(type, cycleHours: shown.cycleHours), "\(design.id), \(type), \(cycle)")
                    #expect(resolve(shown.designID, type, shown.cycleHours) == shown, "\(design.id), \(type), \(cycle)")
                }
            }
        }
    }

    @Test func aChoiceTheDesignSupportsIsNeverChanged() {
        for design in DialDesignCatalog.designs {
            for type in TimeType.allCases {
                for cycle in CycleHours.allCases where design.capabilities.supports(type, cycleHours: cycle) {
                    #expect(resolve(design.id, type, cycle) == DialResolution(designID: design.id, cycleHours: cycle),
                            "\(design.id), \(type), \(cycle)")
                }
            }
        }
    }
}
