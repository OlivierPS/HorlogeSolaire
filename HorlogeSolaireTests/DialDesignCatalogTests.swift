//
//  DialDesignCatalogTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialDesignCatalogTests {

    @Test func identifiersAreUniqueAndIncludeTheDefaultDesign() {
        let ids = DialDesignCatalog.designs.map { $0.id }
        #expect(Set(ids).count == ids.count)
        #expect(ids.contains(ClockSlot.defaultDesignID))
    }

    @Test func lookupFindsEveryDesignOfTheCatalog() {
        for design in DialDesignCatalog.designs {
            #expect(DialDesignCatalog.design(id: design.id).id == design.id)
        }
    }

    @Test func anUnknownIdentifierGivesTheDefaultDesign() {
        #expect(DialDesignCatalog.design(id: "nope").id == ClockSlot.defaultDesignID)
        #expect(DialDesignCatalog.design(id: "").id == ClockSlot.defaultDesignID)
    }

    @Test func theDefaultDesignSupportsEveryTimeTypeOfNormalHoursOnBothCycles() {
        let design = DialDesignCatalog.design(id: ClockSlot.defaultDesignID)
        for type in TimeType.allCases where type != .latin {
            for cycle in CycleHours.allCases {
                #expect(design.capabilities.supports(type, cycleHours: cycle), "\(type), \(cycle)")
            }
        }
    }

    @Test func theClassicLatinDesignsShowOnlyLatinWithoutSecondHandOrDateWindows() {
        for id in ["classiclatin00", "classiclatin01"] {
            let capabilities = DialDesignCatalog.design(id: id).capabilities
            #expect(capabilities.timeTypes == [.latin], "\(id)")
            #expect(capabilities.cycles == Set(CycleHours.allCases), "\(id)")
            #expect(!capabilities.hasSecondHand && !capabilities.hasDateWindows, "\(id)")
        }
    }

    @Test func theClassicDesignsOfNormalHoursNeverShowLatin() {
        for id in ["classic00", "classic01"] {
            let capabilities = DialDesignCatalog.design(id: id).capabilities
            #expect(!capabilities.timeTypes.contains(.latin), "\(id)")
            #expect(capabilities.cycles == Set(CycleHours.allCases), "\(id)")
        }
    }

    @Test func theNightVariantFollowsTheToneInBothHourSystems() {
        #expect(DialDesignCatalog.design(id: "classiclatin00").capabilities.hasNightVariant)
        #expect(DialDesignCatalog.design(id: "classiclatin01").capabilities.hasNightVariant == false)
    }

    @Test func eachToneOfClassicHasItsSiblingInTheOtherHourSystem() {
        #expect(DialDesignCatalog.effectiveID(for: "classic00", timeType: .latin) == "classiclatin00")
        #expect(DialDesignCatalog.effectiveID(for: "classic01", timeType: .latin) == "classiclatin01")
        #expect(DialDesignCatalog.effectiveID(for: "classiclatin00", timeType: .legal) == "classic00")
        #expect(DialDesignCatalog.effectiveID(for: "classiclatin01", timeType: .legal) == "classic01")
        #expect(DialDesignCatalog.effectiveID(for: "noon00", timeType: .latin) == "classiclatin00")
    }

    @Test func theDefaultDesignOfATimeTypeSupportsIt() {
        for type in TimeType.allCases {
            let id = DialDesignCatalog.defaultDesignID(for: type)
            #expect(DialDesignCatalog.design(id: id).capabilities.supports(type, cycleHours: .twelve), "\(type)")
            #expect(id == (type == .latin ? "classiclatin00" : ClockSlot.defaultDesignID), "\(type)")
        }
    }

    @Test func classic00HasANightVariantAndClassic01DoesNot() {
        #expect(DialDesignCatalog.design(id: "classic00").capabilities.hasNightVariant)
        #expect(DialDesignCatalog.design(id: "classic01").capabilities.hasNightVariant == false)
    }

    @Test func theCatalogListsTheDesignsInMenuOrder() {
        #expect(DialDesignCatalog.designs.map { $0.id }
                == ["classic00", "classic01", "classiclatin00", "classiclatin01", "noon00"])
    }

    @Test func everyDesignHasHandSetsWithAUniqueDefault() {
        for design in DialDesignCatalog.designs {
            let ids = design.handSets.map { $0.id }
            #expect(!ids.isEmpty, "\(design.id)")
            #expect(Set(ids).count == ids.count, "\(design.id)")
            #expect(ids.contains(design.defaultHandsID), "\(design.id)")
        }
    }

    @Test func aHandsIdentifierIsKeptWhenKnownAndResolvedToTheDefaultOtherwise() {
        for design in DialDesignCatalog.designs {
            for set in design.handSets {
                #expect(design.resolvedHandsID(set.id) == set.id, "\(design.id)")
            }
            #expect(design.resolvedHandsID(nil) == design.defaultHandsID, "\(design.id)")
            #expect(design.resolvedHandsID("nope") == design.defaultHandsID, "\(design.id)")
            #expect(design.resolvedHandsID("") == design.defaultHandsID, "\(design.id)")
        }
    }

    @Test func classicDesignsOfferDauphineThenBreguet() {
        for design in DialDesignCatalog.designs where design.id.hasPrefix("classic") {
            #expect(design.handSets.map { $0.id } == ["dauphine", "breguet"], "\(design.id)")
            #expect(design.defaultHandsID == "dauphine", "\(design.id)")
            #expect(design.handSets.allSatisfy { HandStyle(rawValue: $0.id) != nil }, "\(design.id)")
        }
    }

    @Test func aDesignThatSupportsTheNewTypeIsNeverReplaced() {
        for design in DialDesignCatalog.designs {
            for type in TimeType.allCases {
                for cycle in CycleHours.allCases where design.capabilities.supports(type, cycleHours: cycle) {
                    #expect(DialDesignCatalog.replacementID(for: design.id, timeType: type, cycleHours: cycle) == nil,
                            "\(design.id), \(type), \(cycle)")
                }
            }
        }
    }

    @Test func aDesignThatCannotShowTheNewTypeGivesWayToTheDefaultDesign() {
        #expect(DialDesignCatalog.replacementID(for: "noon00", timeType: .latin, cycleHours: .twelve) == "classiclatin00")
        #expect(DialDesignCatalog.replacementID(for: "classic00", timeType: .latin, cycleHours: .twelve) == "classiclatin00")
        #expect(DialDesignCatalog.replacementID(for: "classic01", timeType: .latin, cycleHours: .twentyFour) == "classiclatin01")
        #expect(DialDesignCatalog.replacementID(for: "classiclatin01", timeType: .legal, cycleHours: .twelve) == "classic01")
        #expect(DialDesignCatalog.replacementID(for: "noon00", timeType: .legal, cycleHours: .twentyFour) == "classic00")
        #expect(DialDesignCatalog.replacementID(for: "noon00", timeType: .trueSolar, cycleHours: .twelve) == nil)
    }

    @Test func anUnknownDesignIsKeptWhenTheDefaultDesignSuitsTheNewType() {
        #expect(DialDesignCatalog.replacementID(for: "futur99", timeType: .legal, cycleHours: .twelve) == nil)
        #expect(DialDesignCatalog.replacementID(for: "futur99", timeType: .latin, cycleHours: .twelve) == "classiclatin00")
    }

    @Test func designChoicesFollowTheCatalogOrder() {
        for type in TimeType.allCases {
            for cycle in CycleHours.allCases {
                let ids = DialDesignCatalog.designIDs(supporting: type, cycleHours: cycle)
                let classics = type == .latin ? ["classiclatin00", "classiclatin01"] : ["classic00", "classic01"]
                let expected = type == .latin || cycle == .twentyFour ? classics : classics + ["noon00"]
                #expect(ids == expected, "\(type), \(cycle)")
            }
        }
    }
}
