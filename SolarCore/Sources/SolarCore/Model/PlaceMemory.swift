//
//  PlaceMemory.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


//
//  PlaceMemory.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

public enum PlaceRegister: String, CaseIterable, Codable, Sendable {
    case main
    case second
    case third
    case fourth
    case fifth
}

/// Les cinq mémoires de lieux. Seule la Home location est obligatoire.
/// Les mémoires vides sont absentes du JSON : l'ancien format à trois mémoires reste lisible.
public struct PlaceMemory: Equatable, Codable, Sendable {
    public private(set) var main: PlaceRecord
    public private(set) var second: PlaceRecord?
    public private(set) var third: PlaceRecord?
    public private(set) var fourth: PlaceRecord?
    public private(set) var fifth: PlaceRecord?

    public init(main: PlaceRecord, second: PlaceRecord? = nil, third: PlaceRecord? = nil,
                fourth: PlaceRecord? = nil, fifth: PlaceRecord? = nil) {
        self.main = main
        self.second = second
        self.third = third
        self.fourth = fourth
        self.fifth = fifth
    }

    public subscript(slot: PlaceRegister) -> PlaceRecord? {
        switch slot {
        case .main: main
        case .second: second
        case .third: third
        case .fourth: fourth
        case .fifth: fifth
        }
    }

    /// Enregistre un lieu dans une mémoire. Refuse (et renvoie false) un lieu invalide.
    @discardableResult
    public mutating func save(_ record: PlaceRecord, in slot: PlaceRegister) -> Bool {
        let record = record.normalized()
        guard record.isValid else { return false }
        switch slot {
        case .main: main = record
        case .second: second = record
        case .third: third = record
        case .fourth: fourth = record
        case .fifth: fifth = record
        }
        return true
    }

    /// Vide une mémoire. La Home location ne peut pas être vidée (renvoie false).
    @discardableResult
    public mutating func clear(_ slot: PlaceRegister) -> Bool {
        switch slot {
        case .main: return false
        case .second: second = nil
        case .third: third = nil
        case .fourth: fourth = nil
        case .fifth: fifth = nil
        }
        return true
    }
}
