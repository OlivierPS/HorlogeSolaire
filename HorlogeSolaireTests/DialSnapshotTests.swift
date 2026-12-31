import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialSnapshotTests {

    /// Instantané de démonstration : cadran légal, 12 h, clair, 10:09:36 (heure légale de Zurich).
    @Test func legal12hLight() throws {
        let image = try #require(DialSnapshot.render(timeType: .legal))
        DialSnapshot.assertMatches(image, named: "legal-12h-light")
    }

    private static let duskRing = SkyRingConfig(visibility: .nearTwilight, transitionDuration: .thirtyMinutes,
                                                showsGoldenHour: true, upTo: .nautical)

    /// Instant situé `minutes` après (ou avant, si négatif) le début de la zone de transition du soir,
    /// le 21 juin à Lausanne.
    private func eveningInstant(minutesFromStart minutes: Double) throws -> Date {
        let fixture = DialSnapshot.Fixture.self
        let input = ClockInput(instant: fixture.instant, longitudeDeg: fixture.longitudeDeg,
                               latitudeDeg: fixture.latitudeDeg, timeZone: fixture.timeZone, timeType: .legal)
        let state = ClockCalculator.state(for: input)
        let transitions = SkyTransitions.transitions(latDeg: fixture.latitudeDeg, declRad: state.declRad,
                                                     config: Self.duskRing)
        let evening = try #require(transitions.first { $0.start > 720 && $0.end < 1440 })
        let nowMin = state.trueSeconds / 60
        return fixture.instant.addingTimeInterval((evening.start + minutes - nowMin) * 60)
    }

    /// Anneau à pleine opacité : 60 minutes après le début de l’heure dorée du soir.
    @Test func legalDusk12hLight() throws {
        let instant = try eveningInstant(minutesFromStart: 60)
        let image = try #require(DialSnapshot.render(timeType: .legal, instant: instant,
                                                     ringConfig: Self.duskRing))
        DialSnapshot.assertMatches(image, named: "legal-dusk-12h-light")
    }

    /// Anneau en fondu : 15 minutes avant le début de l’heure dorée, soit à mi-fondu (fondu de 30 min).
    @Test func legalDuskFade12hLight() throws {
        let instant = try eveningInstant(minutesFromStart: -15)
        let image = try #require(DialSnapshot.render(timeType: .legal, instant: instant,
                                                     ringConfig: Self.duskRing))
        DialSnapshot.assertMatches(image, named: "legal-dusk-fade-12h-light")
    }
}
