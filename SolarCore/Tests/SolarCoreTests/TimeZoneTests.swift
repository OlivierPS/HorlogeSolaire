//
//  TimeZoneTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation
import Testing
@testable import SolarCore

private func instant(_ iso: String) throws -> Date {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let d = f.date(from: iso) { return d }
    f.formatOptions = [.withInternetDateTime]
    guard let d = f.date(from: iso) else { throw ReferenceFile.LoadError.resourceMissing }
    return d
}

@Suite struct TimeZoneTests {
    @Test func validIdentifiers() {
        #expect(isValidTz("Europe/Zurich"))
        #expect(!isValidTz("Mars/Olympus_Mons"))
    }

    @Test func offsetsMatchReference() throws {
        let cases = try ReferenceFile.load().timezone.offsets
        #expect(cases.count == 11)
        for c in cases {
            let tz = try #require(TimeZone(identifier: c.tz), "\(c.tz)")
            let got = tzOffsetMin(try instant(c.instantUTC), tz)
            #expect(got == Double(c.expectedOffsetMin), "\(c.tz) \(c.instantUTC) got \(got)")
        }
    }

    @Test func civilToInstantMatchesReference() throws {
        let cases = try ReferenceFile.load().timezone.civilToInstant
        #expect(!cases.isEmpty)
        for c in cases {
            let tz = try #require(TimeZone(identifier: c.tz), "\(c.tz)")
            let parts = c.civil.split(whereSeparator: { "-T:".contains($0) }).compactMap { Int($0) }
            try #require(parts.count == 5, "\(c.civil)")
            let got = civilToInstant(year: parts[0], month: parts[1], day: parts[2],
                                     hour: parts[3], minute: parts[4], timeZone: tz)
            let want = try instant(c.expectedInstantUTC)
            #expect(abs(got.timeIntervalSince1970 - want.timeIntervalSince1970) < 0.001,
                    "\(c.tz) \(c.civil)")
        }
    }
}
