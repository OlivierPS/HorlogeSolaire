//
//  LatinReferenceData.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

struct LatinReferenceData: Decodable, Sendable {
    struct TauCase: Decodable, Sendable {
        let H0: Double
        let trueMin: Double
        let expected: Double?
    }
    struct HourCase: Decodable, Sendable {
        struct Expected: Decodable, Sendable {
            let name: String
            let period: String
            let length: Double
        }
        let H0: Double
        let trueMin: Double
        let expected: Expected?
    }
    struct ToTrueCase: Decodable, Sendable {
        let H0: Double
        let tau: Double
        let expected: Double
    }
    let latinTau: [TauCase]
    let latinHour: [HourCase]
    let latinToTrue: [ToTrueCase]
}

enum LatinReferenceFile {
    static func load() throws -> LatinReferenceData {
        let name = "heure-solaire-latin-reference"
        let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Resources")
            ?? Bundle.module.url(forResource: name, withExtension: "json")
        guard let url else { throw ReferenceFile.LoadError.resourceMissing }
        return try JSONDecoder().decode(LatinReferenceData.self, from: Data(contentsOf: url))
    }
}
