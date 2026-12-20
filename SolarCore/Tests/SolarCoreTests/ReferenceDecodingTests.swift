import Testing

@Suite struct ReferenceDecodingTests {
    @Test func sectionsDecodeWithExpectedCounts() throws {
        let ref = try ReferenceFile.load()
        #expect(ref.sun.count == 13)
        #expect(ref.altitude.count == 84)
        #expect(ref.hourAngle.count == 105)
        #expect(ref.daylight.count == 35)
        #expect(ref.zones.count == 18)
        #expect(ref.seasons.count == 4)
        #expect(ref.eotPoints.count == 3)
        #expect(ref.format.count == 28)
        #expect(ref.timezone.offsets.count == 11)
        #expect(!ref.timezone.civilToInstant.isEmpty)
        #expect(ref.meeus_example_25a.tolerance_abs_deg == 0.00005)
    }
}
