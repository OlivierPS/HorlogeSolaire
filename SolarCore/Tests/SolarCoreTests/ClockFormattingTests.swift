//
//  ClockFormattingTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Testing
@testable import SolarCore

@Suite struct ClockFormattingTests {
    @Test func otherFormatsMatchReference() throws {
        let all = try ReferenceFile.load().format
        let cases = all.filter { $0.fn != "fmtTau" }
        #expect(all.count == 28)
        #expect(cases.count == 19)

        for c in cases {
            let x = try #require(c.args.first, "\(c.fn) args")
            let got: String
            switch c.fn {
            case "fmtTau12": got = fmtTau12(x)
            case "signed": got = signed(x)
            case "hms": got = hms(x)
            case "hm": got = hm(x)
            case "duration": got = duration(x)
            default:
                Issue.record("Unknown function \(c.fn)")
                continue
            }
            #expect(got == c.expected, "\(c.fn)(\(x))")
        }
    }
}
