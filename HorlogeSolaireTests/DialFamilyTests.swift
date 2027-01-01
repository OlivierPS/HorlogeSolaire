//
//  DialFamilyTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import Testing
import SolarCore
@testable import HorlogeSolaire

/// Un faux design : seuls sa famille, sa teinte et ses capacités comptent pour ces tests.
private nonisolated struct StubDesign: DialDesign {
    let id: String
    let familyID: String
    let toneID: String
    let capabilities: DialCapabilities
    var title: LocalizedStringResource { "Stub" }
    let handSets = [DialHandSet(id: "a", title: "A")]
    func secondHandColor(variant: DialVariant) -> Color { .clear }
    func draw(into context: inout GraphicsContext, model: DialRenderModel) {}
}

@MainActor
struct DialFamilyTests {

    private let normal: Set<TimeType> = [.trueSolar, .meanSolar, .legal]

    /// Une famille « f » (normal clair et foncé, plus un latin pour chaque teinte demandée) et un design seul, en 12 h.
    private func catalog(latinTones: [String]) -> [any DialDesign] {
        var list: [any DialDesign] = [
            StubDesign(id: "classic00", familyID: "f", toneID: "light", capabilities: DialCapabilities(timeTypes: normal)),
            StubDesign(id: "classic01", familyID: "f", toneID: "dark", capabilities: DialCapabilities(timeTypes: normal)),
            StubDesign(id: "solo", familyID: "g", toneID: "dark",
                       capabilities: DialCapabilities(timeTypes: normal, cycles: [.twelve]))
        ]
        for tone in latinTones {
            list.append(StubDesign(id: "latin-\(tone)", familyID: "f", toneID: tone,
                                   capabilities: DialCapabilities(timeTypes: [.latin])))
        }
        return list
    }

    @Test func aDesignThatShowsTheTypeIsKept() {
        let designs = catalog(latinTones: ["light", "dark"])
        #expect(DialDesignCatalog.effectiveID(for: "classic01", timeType: .legal, in: designs) == "classic01")
        #expect(DialDesignCatalog.effectiveID(for: "solo", timeType: .legal, in: designs) == "solo",
                "le tour de cadran ne compte pas ici : il s’adapte au design")
    }

    @Test func theSiblingOfTheSameToneTakesOver() {
        let designs = catalog(latinTones: ["light", "dark"])
        #expect(DialDesignCatalog.effectiveID(for: "classic01", timeType: .latin, in: designs) == "latin-dark")
        #expect(DialDesignCatalog.effectiveID(for: "classic00", timeType: .latin, in: designs) == "latin-light")
    }

    @Test func anotherToneOfTheFamilyTakesOverWhenTheSameToneIsMissing() {
        let designs = catalog(latinTones: ["light"])
        #expect(DialDesignCatalog.effectiveID(for: "classic01", timeType: .latin, in: designs) == "latin-light")
    }

    @Test func aDesignAloneInItsFamilyTakesTheDesignOfTheSameToneOutsideIt() {
        let designs = catalog(latinTones: ["light", "dark"])
        #expect(DialDesignCatalog.effectiveID(for: "solo", timeType: .latin, in: designs) == "latin-dark")
    }

    @Test func aDesignAloneInItsFamilyGivesWayToTheDefaultDesignWhenNoToneMatches() {
        let designs = catalog(latinTones: ["light"])
        #expect(DialDesignCatalog.effectiveID(for: "solo", timeType: .latin, in: designs) == "latin-light")
    }

    @Test func anUnknownDesignStartsFromTheDefaultDesign() {
        let designs = catalog(latinTones: ["light", "dark"])
        #expect(DialDesignCatalog.effectiveID(for: "nope", timeType: .latin, in: designs) == "latin-light")
        #expect(DialDesignCatalog.effectiveID(for: "nope", timeType: .legal, in: designs) == "classic00")
    }

    @Test func everyDesignOfTheCatalogHasAFamilyAndATone() {
        for design in DialDesignCatalog.designs {
            #expect(!design.familyID.isEmpty, "\(design.id)")
            #expect(!design.toneID.isEmpty, "\(design.id)")
        }
        #expect(Set(DialDesignCatalog.designs.map { $0.familyID }) == [DialFamily.classic, DialFamily.noon, DialFamily.noonGlass,
                DialFamily.sextantSteel, DialFamily.sextantGold])
    }

    @Test func twoDesignsOfTheSameFamilyAndToneNeverShowTheSameTimeType() {
        let designs = DialDesignCatalog.designs
        for a in designs {
            for b in designs where a.id < b.id && a.familyID == b.familyID && a.toneID == b.toneID {
                #expect(a.capabilities.timeTypes.isDisjoint(with: b.capabilities.timeTypes),
                        "\(a.id) et \(b.id) : le frère serait ambigu")
            }
        }
    }

    @Test func theEffectiveDesignOfTheCurrentCatalogNeverChangesWhenTheTypeIsShown() {
        for design in DialDesignCatalog.designs {
            for type in design.capabilities.timeTypes {
                #expect(DialDesignCatalog.effectiveID(for: design.id, timeType: type) == design.id, "\(design.id), \(type)")
            }
        }
    }
}
