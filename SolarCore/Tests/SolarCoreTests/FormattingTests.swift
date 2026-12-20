import Foundation
import Testing
@testable import SolarCore

struct FormatCase: Decodable {
    let fn: String
    let args: [Double]
    let expected: String
}

private struct Reference: Decodable {
    let format: [FormatCase]
}

private func loadFormatCases() throws -> [FormatCase] {
    let name = "heure-solaire-tests-reference"
    let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Resources")
        ?? Bundle.module.url(forResource: name, withExtension: "json")
    let fileURL = try #require(url, "JSON de référence introuvable dans le bundle de test")
    let data = try Data(contentsOf: fileURL)
    return try JSONDecoder().decode(Reference.self, from: data).format
}

@Suite("Formatage")
struct FormattingTests {
    @Test("fmtTau correspond aux valeurs de référence")
    func fmtTauMatchesReference() throws {
        let cases = try loadFormatCases().filter { $0.fn == "fmtTau" }
        #expect(cases.count == 9)
        for c in cases {
            let tau = try #require(c.args.first)
            #expect(fmtTau(tau) == c.expected, "fmtTau(\(tau))")
        }
    }
}
