//
//  SkyRingConfigTests.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation
import Testing
@testable import SolarCore

@Suite struct SkyRingConfigTests {
    @Test func standardKeepsThePreviousDefaults() {
        let config = SkyRingConfig.standard
        #expect(config.visibility == .nearTwilight)
        #expect(config.transitionDuration == .thirtyMinutes)
        #expect(config.showsGoldenHour)
        #expect(config.upTo == .civil)
    }

    @Test func fadePresets() {
        #expect(RingTransitionDuration.allCases.map(\.rawValue) == [0, 10, 20, 30, 60])
        #expect(RingTransitionDuration.off.minutes == 0)
        #expect(RingTransitionDuration.thirtyMinutes.minutes == 30)
    }

    @Test func codableRoundTrip() throws {
        let config = SkyRingConfig(visibility: .always, transitionDuration: .sixtyMinutes,
                                   showsGoldenHour: false, upTo: .astronomical)
        let data = try JSONEncoder().encode(config)
        #expect(try JSONDecoder().decode(SkyRingConfig.self, from: data) == config)
    }

    @Test func rawValuesAreStable() {
        #expect(RingVisibility.allCases.map(\.rawValue) == ["never", "nearTwilight", "always"])
        #expect(TwilightLimit.allCases.map(\.rawValue) == ["none", "civil", "nautical", "astronomical"])
    }

    @Test func altitudeBand() {
        let gold = SolarConstants.goldenMaxDeg
        let horizon = SolarConstants.horizonDeg
        #expect(SkyRingConfig(upTo: .civil).altitudeBand?.low == -6)
        #expect(SkyRingConfig(upTo: .civil).altitudeBand?.high == gold)
        #expect(SkyRingConfig(showsGoldenHour: false, upTo: .nautical).altitudeBand?.low == -12)
        #expect(SkyRingConfig(showsGoldenHour: false, upTo: .nautical).altitudeBand?.high == horizon)
        #expect(SkyRingConfig(upTo: .astronomical).altitudeBand?.low == -18)
        #expect(SkyRingConfig(upTo: .noTwilight).altitudeBand?.low == horizon)
        #expect(SkyRingConfig(upTo: .noTwilight).altitudeBand?.high == gold)
        #expect(SkyRingConfig(showsGoldenHour: false, upTo: .noTwilight).altitudeBand == nil)
    }

    @Test func shownZonesFollowTheLimitCumulatively() {
        let civil = SkyRingConfig(upTo: .civil)
        #expect(civil.shows(.gold))
        #expect(civil.shows(.civil))
        #expect(!civil.shows(.naut))
        #expect(!civil.shows(.astro))

        let nautical = SkyRingConfig(upTo: .nautical)
        #expect(nautical.shows(.civil))
        #expect(nautical.shows(.naut))
        #expect(!nautical.shows(.astro))

        let astro = SkyRingConfig(showsGoldenHour: false, upTo: .astronomical)
        #expect(!astro.shows(.gold))
        #expect(astro.shows(.civil))
        #expect(astro.shows(.naut))
        #expect(astro.shows(.astro))

        let none = SkyRingConfig(upTo: .noTwilight)
        #expect(none.shows(.gold))
        #expect(!none.shows(.civil))
    }

    @Test func dayAndNightAreNeverDrawn() {
        for limit in TwilightLimit.allCases {
            let config = SkyRingConfig(upTo: limit)
            #expect(!config.shows(.day))
            #expect(!config.shows(.night))
        }
    }
}
