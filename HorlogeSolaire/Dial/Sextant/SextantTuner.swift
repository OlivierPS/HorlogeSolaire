//
//  SextantTuner.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 02.01.2027.
//

#if DEBUG
import SwiftUI
import SolarCore

/// Outil de réglage à l’œil du design Sextant (aperçu Xcode seulement, absent de l’app livrée). Les curseurs modifient une copie
/// de `SextantMetrics` ; « Copy Swift code » copie le texte qui remplace la ligne `static let standard = SextantMetrics()` (il ne
/// liste que les valeurs qui diffèrent de celles déclarées). La scène est fixe : heure légale de Greenwich, 21 juin 2026,
/// 10 h 09 min 36 s. Trois scènes : la date (jour et quantième), les secondes en chiffres (à la place du jour), et l’heure en
/// chiffres (sans date). Les minutes de l’heure en chiffres sont fixées à 6 h ; les heures (et le jour) et les secondes (et
/// le quantième) se règlent avec « Weekday, hours » et « Date, seconds ».
private struct SextantTuner: View {
    private enum Shown: String, CaseIterable, Identifiable {
        case date = "Date", seconds = "Seconds", time = "Time digits"
        var id: String { rawValue }
    }

    @State private var metrics = SextantMetrics.standard
    @State private var night = false
    @State private var bezel = SextantDesign.Bezel.gold
    @State private var scene = Shown.date
    @State private var showsSecondHand = true

    private static let fixed: (state: ClockState, ring: SkyRing, day: Int, weekday: Int) = {
        let place = PlaceRecord.greenwich
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = place.timeZone ?? .gmt
        let instant = calendar.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 10, minute: 9, second: 36)) ?? .now
        let input = ClockInput(instant: instant, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                               timeZone: place.timeZone ?? .gmt, timeType: .legal)
        let state = ClockCalculator.state(for: input)
        let ring = SkyRingCalculator.ring(for: state, input: input,
                                          config: SkyRingConfig(visibility: .always), isExploring: false)
        return (state, ring, ClockCalculator.dayOfMonth(for: state, input: input),
                ClockCalculator.weekday(for: state, input: input))
    }()

    var body: some View {
        TunerScaffold { dial } controls: { controls }
    }

    private var dial: some View {
        let design = SextantDesign(bezel: bezel, metrics: metrics)
        let variant: DialVariant = night ? .night : .day
        let model = DialRenderModel(
            state: Self.fixed.state, ring: Self.fixed.ring, dayNight: .symbol, isDaytime: !night, variant: variant,
            dayOfMonth: scene == .time ? nil : Self.fixed.day, weekday: scene == .time ? nil : Self.fixed.weekday,
            handsID: nil, separators: false, numericSeconds: scene != .date)
        return ZStack {
            Canvas { context, size in
                let scale = min(size.width, size.height) / 400
                context.translateBy(x: size.width / 2, y: size.height / 2)
                context.scaleBy(x: scale, y: scale)
                design.draw(into: &context, model: model)
            }
            if showsSecondHand && scene == .date {
                SecondHandView(date: Date(timeIntervalSince1970: 36), color: design.secondHandColor(variant: variant),
                               shape: design.secondHandShape(variant: variant))
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker(selection: $scene) {
                ForEach(Shown.allCases) { Text(verbatim: $0.rawValue).tag($0) }
            } label: { Text(verbatim: "Shown") }
                .pickerStyle(.segmented)
            Toggle(isOn: $night) { Text(verbatim: "Night") }
            Toggle(isOn: Binding(get: { bezel == .gold }, set: { bezel = $0 ? .gold : .steel })) {
                Text(verbatim: "Gold bezel")
            }
            Toggle(isOn: $showsSecondHand) { Text(verbatim: "Second hand (Date scene)") }

            TunerHeader("Weekday, hours")
            slider("Minute mark (35 = 7 h)", $metrics.weekdayMinute, 30...40, step: 0.05)
            TunerHeader("Date, seconds")
            slider("Minute mark (25 = 5 h)", $metrics.dateMinute, 20...30, step: 0.05)
            TunerHeader("Digits (all groups)")
            slider("Radius", $metrics.dateRadius, 90...160, step: 0.5)
            slider("Height", $metrics.dateSize, 16...60, step: 0.5)
            slider("Width ratio", $metrics.dateWidthRatio, 0.4...1, step: 0.005)
            slider("Thickness ratio", $metrics.dateThicknessRatio, 0.06...0.25, step: 0.005)
            slider("Gap ratio", $metrics.dateGapRatio, 0...0.08, step: 0.002)
            slider("Spacing ratio", $metrics.dateSpacingRatio, 0...0.4, step: 0.005)
            slider("Skew", $metrics.dateSkew, -0.4...0.4, step: 0.01)
            slider("Unlit segments", $metrics.dateGhostOpacity, 0...0.4, step: 0.01)
            Picker(selection: $metrics.dateDigits) {
                Text(verbatim: "Left").tag(SextantMetrics.DateDigits.leftAligned)
                Text(verbatim: "Right").tag(SextantMetrics.DateDigits.rightAligned)
                Text(verbatim: "Zero").tag(SextantMetrics.DateDigits.zeroPadded)
            } label: { Text(verbatim: "Single digit") }
                .pickerStyle(.segmented)
            Picker(selection: $metrics.timeSeparator) {
                Text(verbatim: "Colon").tag(SextantMetrics.TimeSeparator.colon)
                Text(verbatim: "Dot").tag(SextantMetrics.TimeSeparator.dot)
            } label: { Text(verbatim: "Hours separator") }
                .pickerStyle(.segmented)
            Toggle(isOn: $metrics.timeIs24Hour) { Text(verbatim: "24-hour time digits") }

            TunerHeader("Hour hand")
            slider("Stem length", $metrics.hour.stemLength, 10...70, step: 0.5)
            slider("Index length", $metrics.hour.indexLength, 30...120, step: 0.5)
            TunerHeader("Minute hand")
            slider("Stem length", $metrics.minute.stemLength, 10...70, step: 0.5)
            slider("Index length", $metrics.minute.indexLength, 50...150, step: 0.5)
            TunerHeader("Hands (both)")
            slider("Stem width", $metrics.stemWidth, 1...8, step: 0.1)
            slider("Index width", $metrics.indexWidth, 4...16, step: 0.1)
            slider("Lume end inset", $metrics.lumeEndInset, 1...10, step: 0.1)
            slider("Lume side inset", $metrics.lumeSideInset, 0.5...5, step: 0.1)
            slider("Hub radius", $metrics.hubRadius, 3...16, step: 0.1)
            slider("Pin radius", $metrics.pinRadius, 0...6, step: 0.1)
            slider("Step (s, 0 = continuous)", $metrics.handStepSeconds, 0...60, step: 1)
            TunerHeader("Second hand")
            slider("Tip", $metrics.secondTip, 120...190, step: 0.5)
            slider("Tail", $metrics.secondTail, 0...60, step: 0.5)
            slider("Width", $metrics.secondWidth, 0.3...3, step: 0.1)
            slider("Cap radius", $metrics.secondCapRadius, 1...8, step: 0.1)
            TunerHeader("Gold graduations")
            slider("Dot center radius", $metrics.goldDotCenterRadius, 165...190, step: 0.25)
            slider("Dot radius", $metrics.goldDotRadius, 2...10, step: 0.1)
            slider("Gold dot rim width", $metrics.goldDotRimWidth, 0...2, step: 0.05)
            slider("Paint inset ratio", $metrics.goldDotPaintInsetRatio, 0...0.35, step: 0.01)
            slider("Night dot metal opacity", $metrics.goldDotNightMetalOpacity, 0...0.3, step: 0.01)
            slider("Day dot relief", $metrics.goldDotDayRelief, 0...0.35, step: 0.01)
            slider("Night dot relief", $metrics.goldDotNightRelief, 0...0.15, step: 0.005)
            slider("Dot light X", $metrics.goldDotLightX, -0.7...0.7, step: 0.05)
            slider("Dot light Y", $metrics.goldDotLightY, -0.7...0.7, step: 0.05)
            slider("Gold tick outer radius", $metrics.goldTickOuterRadius, 165...194, step: 0.25)
            slider("Gold short tick outer radius", $metrics.goldShortTickOuterRadius, 165...194, step: 0.25)
            slider("Gold tick inner radius", $metrics.goldTickInnerRadius, 155...188, step: 0.25)
            slider("Gold tick width", $metrics.goldTickWidth, 0.3...2.5, step: 0.05)
            if bezel == .gold {
                let pointInner = metrics.goldDotCenterRadius - metrics.goldDotRadius - metrics.goldDotRimWidth / 2
                let pointOuter = metrics.goldDotCenterRadius + metrics.goldDotRadius + metrics.goldDotRimWidth / 2
                let tickMin = min(metrics.goldTickOuterRadius, metrics.goldShortTickOuterRadius)
                let tickMax = max(metrics.goldTickOuterRadius, metrics.goldShortTickOuterRadius)
                if pointInner < metrics.goldFaceRadius || pointOuter > metrics.goldTrackOuterRadius
                    || metrics.goldTickInnerRadius < metrics.goldFaceRadius || tickMax > metrics.goldTrackOuterRadius
                    || metrics.goldTickInnerRadius > tickMin || metrics.goldFaceRadius >= metrics.goldTrackOuterRadius
                    || metrics.goldTrackOuterRadius > metrics.goldOuterRadius {
                    Text(verbatim: "Gold geometry: marks outside the track, or radii out of order.")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            TunerHeader("Steel graduations")
            slider("Outer radius", $metrics.tickOuterRadius, 150...180, step: 0.5)
            slider("Short tick outer radius", $metrics.shortTickOuterRadius, 150...180, step: 0.5)
            slider("Inner radius", $metrics.tickInnerRadius, 140...175, step: 0.5)
            slider("Tick width", $metrics.tickWidth, 0.5...5, step: 0.1)
            slider("Dot highlight X", $metrics.dotHighlightX, -0.6...0.6, step: 0.02)
            slider("Dot highlight Y", $metrics.dotHighlightY, -0.6...0.6, step: 0.02)
            slider("Dot rim width", $metrics.dotRimWidth, 0...2, step: 0.1)
            TunerHeader("Ring and symbol")
            slider("Ring radius", $metrics.ringRadius, 120...195, step: 0.5)
            slider("Ring width", $metrics.ringWidth, 0.5...6, step: 0.1)
            slider("Night ring dimming", $metrics.nightRingDimming, 0...1, step: 0.05)
            slider("Separator half length", $metrics.ringSeparatorHalfLength, 2...10, step: 0.5)
            slider("Symbol Y", $metrics.symbolY, 60...170, step: 0.5)
            TunerHeader("Gold surfaces")
            slider("Gold outer radius", $metrics.goldOuterRadius, 190...200, step: 0.5)
            slider("Track outer radius", $metrics.goldTrackOuterRadius, 180...199, step: 0.5)
            slider("Gold face radius", $metrics.goldFaceRadius, 150...188, step: 0.5)
            slider("Night bezel opacity", $metrics.goldNightBezelOpacity, 0...0.3, step: 0.01)
            TunerHeader("Steel bezel and face")
            slider("Outer radius", $metrics.outerRadius, 190...200, step: 0.5)
            slider("Separator radius", $metrics.separatorRadius, 176...199, step: 0.5)
            slider("Inner ring radius", $metrics.innerRingRadius, 170...195, step: 0.5)
            slider("Inner ring width", $metrics.innerRingWidth, 1...14, step: 0.5)
            slider("Face radius", $metrics.faceRadius, 165...195, step: 0.5)
            TunerHeader("Night glow (lume)")
            slider("Spread", $metrics.lumeGlowSpread, 0...8, step: 0.1)
            slider("Opacity", $metrics.lumeGlowOpacity, 0...1, step: 0.05)
            slider("Steps", Binding(get: { Double(metrics.lumeGlowSteps) },
                                    set: { metrics.lumeGlowSteps = Int($0.rounded()) }), 1...10, step: 1)

            HStack {
                Button("Copy Swift code") { TunerPasteboard.copy(metrics.swiftSource) }
                Button("Reset") { metrics = .standard }
            }
            .padding(.top, 8)
            Text(metrics.swiftSource)
                .font(.system(size: 9, design: .monospaced))
                .textSelection(.enabled)
        }
        .font(.callout)
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                        step: Double = 0.1) -> some View {
        TunerSlider(title, value, range, step: step)
    }
}

private extension SextantMetrics {
    /// Le texte Swift de `standard` : les seules valeurs qui diffèrent de celles déclarées (`SextantMetrics()`).
    var swiftSource: String {
        let base = SextantMetrics()
        var lines: [String] = []
        func number(_ name: String, _ path: KeyPath<SextantMetrics, Double>) {
            let value = self[keyPath: path]
            if abs(value - base[keyPath: path]) > 1e-9 { lines.append("        m.\(name) = \(tunerNumber(value))") }
        }
        func hand(_ name: String, _ value: Hand, _ reference: Hand) {
            guard abs(value.stemLength - reference.stemLength) > 1e-9 || abs(value.indexLength - reference.indexLength) > 1e-9
            else { return }
            lines.append("        m.\(name) = Hand(stemLength: \(tunerNumber(value.stemLength)), "
                         + "indexLength: \(tunerNumber(value.indexLength)))")
        }
        hand("hour", hour, base.hour)
        hand("minute", minute, base.minute)
        number("stemWidth", \.stemWidth); number("indexWidth", \.indexWidth)
        number("lumeEndInset", \.lumeEndInset); number("lumeSideInset", \.lumeSideInset)
        number("hubRadius", \.hubRadius); number("pinRadius", \.pinRadius)
        number("outerRadius", \.outerRadius); number("separatorRadius", \.separatorRadius)
        number("innerRingRadius", \.innerRingRadius); number("innerRingWidth", \.innerRingWidth)
        number("faceRadius", \.faceRadius)
        number("goldOuterRadius", \.goldOuterRadius)
        number("goldTrackOuterRadius", \.goldTrackOuterRadius)
        number("goldFaceRadius", \.goldFaceRadius)
        number("goldNightBezelOpacity", \.goldNightBezelOpacity)
        number("goldDotCenterRadius", \.goldDotCenterRadius)
        number("goldDotRadius", \.goldDotRadius)
        number("goldDotRimWidth", \.goldDotRimWidth)
        number("goldDotPaintInsetRatio", \.goldDotPaintInsetRatio)
        number("goldDotDayRelief", \.goldDotDayRelief)
        number("goldDotNightRelief", \.goldDotNightRelief)
        number("goldDotLightX", \.goldDotLightX)
        number("goldDotLightY", \.goldDotLightY)
        number("goldDotNightMetalOpacity", \.goldDotNightMetalOpacity)
        number("goldTickOuterRadius", \.goldTickOuterRadius)
        number("goldShortTickOuterRadius", \.goldShortTickOuterRadius)
        number("goldTickInnerRadius", \.goldTickInnerRadius)
        number("goldTickWidth", \.goldTickWidth)
        number("tickOuterRadius", \.tickOuterRadius); number("shortTickOuterRadius", \.shortTickOuterRadius)
        number("tickInnerRadius", \.tickInnerRadius); number("tickWidth", \.tickWidth)
        number("dotHighlightX", \.dotHighlightX); number("dotHighlightY", \.dotHighlightY)
        number("dotRimWidth", \.dotRimWidth)
        number("weekdayMinute", \.weekdayMinute); number("dateMinute", \.dateMinute)
        number("dateRadius", \.dateRadius); number("dateSize", \.dateSize)
        number("dateWidthRatio", \.dateWidthRatio); number("dateThicknessRatio", \.dateThicknessRatio)
        number("dateGapRatio", \.dateGapRatio); number("dateSpacingRatio", \.dateSpacingRatio)
        number("dateSkew", \.dateSkew); number("dateGhostOpacity", \.dateGhostOpacity)
        if dateDigits != base.dateDigits { lines.append("        m.dateDigits = .\(dateDigits)") }
        if timeSeparator != base.timeSeparator { lines.append("        m.timeSeparator = .\(timeSeparator)") }
        if timeIs24Hour != base.timeIs24Hour { lines.append("        m.timeIs24Hour = \(timeIs24Hour)") }
        number("handStepSeconds", \.handStepSeconds)
        number("secondTip", \.secondTip); number("secondTail", \.secondTail)
        number("secondWidth", \.secondWidth); number("secondCapRadius", \.secondCapRadius)
        number("ringRadius", \.ringRadius); number("ringWidth", \.ringWidth)
        number("nightRingDimming", \.nightRingDimming); number("ringSeparatorHalfLength", \.ringSeparatorHalfLength)
        number("symbolY", \.symbolY)
        number("lumeGlowSpread", \.lumeGlowSpread); number("lumeGlowOpacity", \.lumeGlowOpacity)
        if lumeGlowSteps != base.lumeGlowSteps { lines.append("        m.lumeGlowSteps = \(lumeGlowSteps)") }
        guard !lines.isEmpty else { return "    static let standard = SextantMetrics()" }
        return "    static let standard: SextantMetrics = {\n        var m = SextantMetrics()\n"
            + lines.joined(separator: "\n") + "\n        return m\n    }()"
    }
}

#Preview("Sextant, tuner", traits: .fixedLayout(width: 1320, height: 860)) {
    SextantTuner()
}
#endif
