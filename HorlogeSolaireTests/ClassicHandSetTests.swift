//
//  ClassicHandSetTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import Testing
@testable import HorlogeSolaire

/// Les jeux d’aiguilles de Classic, comme des données : ceux d’origine, et des garde-fous pour les variantes.
@MainActor
struct ClassicHandSetTests {
    private let sets = ClassicHandSet.standard
    private let metrics = ClassicMetrics.standard

    @Test func theStandardSetsAreDauphineThenBreguet() {
        #expect(sets.map { $0.id } == ["dauphine", "breguet"])
        #expect(Set(sets.map { $0.id }).count == sets.count)
    }

    @Test func theDauphineSetKeepsItsOriginalGeometry() throws {
        guard case let .dauphine(hour, minute) = try #require(sets.first { $0.id == "dauphine" }).shape else {
            Issue.record("la forme de « dauphine » n’est pas une Dauphine")
            return
        }
        #expect(hour == DauphineHand(tip: 108, shoulderHalfWidth: 8, shoulderDistance: 34, tail: 16))
        #expect(minute == DauphineHand(tip: 158, shoulderHalfWidth: 5.5, shoulderDistance: 44, tail: 22))
    }

    @Test func theBreguetSetKeepsItsOriginalGeometry() throws {
        guard case let .breguet(hour, minute) = try #require(sets.first { $0.id == "breguet" }).shape else {
            Issue.record("la forme de « breguet » n’est pas une Breguet")
            return
        }
        #expect(hour.tipY == -114 && hour.ringY == -78 && hour.ringR == 8.5)
        #expect(minute.tipY == -162 && minute.ringY == -128 && minute.ringR == 6)
    }

    @Test func everyHandIsSaneAndShorterThanTheIndexes() {
        for set in sets {
            switch set.shape {
            case let .dauphine(hour, minute):
                for hand in [hour, minute] {
                    #expect(hand.shoulderHalfWidth > 0 && hand.tail > 0, "\(set.id)")
                    #expect(hand.shoulderDistance > 0 && hand.shoulderDistance < hand.tip, "\(set.id)")
                }
                #expect(hour.length < minute.length, "\(set.id)")
                #expect(minute.length < metrics.tickOuterRadius, "\(set.id)")
            case let .breguet(hour, minute):
                for hand in [hour, minute] {
                    #expect(hand.neck > 0 && hand.neck <= hand.base && hand.tail > 0, "\(set.id)")
                    #expect(hand.ringR > 0 && hand.ringW > 0 && hand.tipW > 0, "\(set.id)")
                    #expect(hand.tipY < hand.ringY - hand.ringR, "\(set.id) : la pointe est au-dessus de l’anneau")
                    #expect(hand.ringY + hand.ringR < 0, "\(set.id) : l’anneau est au-dessus du pivot")
                }
                #expect(hour.length < minute.length, "\(set.id)")
                #expect(minute.length < metrics.tickOuterRadius, "\(set.id)")
            }
        }
    }

    @Test func aDesignOffersItsOwnSetsAndTheFirstOneIsTheDefault() {
        let custom = ClassicHandSet(id: "custom", title: "Custom", shape: sets[0].shape)
        let design = ClassicDesign(style: .light, hands: [custom])
        #expect(design.handSets.map { $0.id } == ["custom"])
        #expect(design.defaultHandsID == "custom")
        #expect(design.resolvedHandsID("dauphine") == "custom", "un jeu que le design n’a pas donne le jeu par défaut")
        #expect(ClassicDesign(style: .dark).handSets.map { $0.id } == ["dauphine", "breguet"])
    }
}
