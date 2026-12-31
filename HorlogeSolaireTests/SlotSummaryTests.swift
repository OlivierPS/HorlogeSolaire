import Testing
@testable import HorlogeSolaire

@MainActor
struct SlotSummaryTests {

    @Test func aNameAloneStandsForTheCompactLine() {
        let summary = SlotSummary(name: "Mon slot", place: "Tokyo", timeType: "Legal")
        #expect(summary.compactParts() == ["Mon slot"], "Le nom saisi suffit")
        #expect(summary.compactParts(withPlace: false) == ["Mon slot"], "Même sans le lieu")
    }

    @Test func withoutNameAtHomeOnlyTheTimeTypeRemains() {
        let summary = SlotSummary(name: nil, place: "Lausanne", timeType: "Solar", placeIsHome: true)
        #expect(summary.compactParts() == ["Solar"], "Home est omis")
    }

    @Test func withoutNameElsewhereThePlaceAndTheTimeTypeRemain() {
        let summary = SlotSummary(name: nil, place: "Tokyo", timeType: "Mean solar")
        #expect(summary.compactParts() == ["Tokyo", "Mean solar"], "Lieu puis type d’heure")
        #expect(summary.compactParts(withPlace: false) == ["Mean solar"], "Le lieu disparaît d’abord")
    }

    @Test func withoutNameAndWithoutPlaceOnlyTheTimeTypeRemains() {
        let summary = SlotSummary(name: nil, place: nil, timeType: "Latin")
        #expect(summary.compactParts() == ["Latin"], "Pas de lieu")
    }

    @Test func theFullLineIsUnchanged() {
        let summary = SlotSummary(name: "Mon slot", place: "Tokyo", timeType: "Legal")
        #expect(summary.parts() == ["Mon slot", "Tokyo", "Legal"], "Nom, lieu, type d’heure")
        #expect(summary.parts(withPlace: false) == ["Mon slot", "Legal"], "Sans le lieu")
    }
}
