import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct DialSnapshotTests {

    /// Instantané de démonstration : cadran légal, 12 h, clair, 10:09:36 (heure légale de Zurich).
    @Test func legal12hLight() throws {
        let image = try #require(DialSnapshot.render(dial: .legal))
        DialSnapshot.assertMatches(image, named: "legal-12h-light")
    }
}
