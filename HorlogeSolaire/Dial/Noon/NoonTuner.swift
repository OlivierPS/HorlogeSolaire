//
//  NoonTuner.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

#if DEBUG
import SwiftUI
import SolarCore
#if canImport(AppKit)
import AppKit
#else
import UIKit
#endif

/// Outil de réglage à l’œil du design Noon (aperçu Xcode seulement, absent de l’app livrée).
/// Les curseurs modifient une copie de `NoonMetrics` ; « Copy Swift code » en copie le texte, à coller à la place de
/// `NoonMetrics.standard`. Le symbole jour/nuit est affiché avec la variante choisie, pour pouvoir régler sa position.
private struct NoonTuner: View {
    @State private var metrics = NoonMetrics.standard
    @State private var night = false
    @State private var long = false

    /// Une scène fixe : cadran légal, 10 h 10, anneau toujours visible.
    private static let scene: (state: ClockState, ring: SkyRing) = {
        let place = PlaceRecord.greenwich
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = place.timeZone ?? .gmt
        let instant = calendar.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 10, minute: 10)) ?? .now
        let input = ClockInput(instant: instant, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                               timeZone: place.timeZone ?? .gmt, timeType: .legal)
        let state = ClockCalculator.state(for: input)
        let ring = SkyRingCalculator.ring(for: state, input: input,
                                          config: SkyRingConfig(visibility: .always), isExploring: false)
        return (state, ring)
    }()

    private var hands: Binding<NoonMetrics.HandPair> { long ? $metrics.longHands : $metrics.regularHands }

    /// Le bord de verre, ou celui par défaut tant qu’il n’y en a pas.
    private var edge: Binding<NoonMetrics.GlassEdge> {
        Binding(get: { metrics.glassEdge ?? .standard }, set: { metrics.glassEdge = $0 })
    }

    /// L’interrupteur « Glass edge » : allumé, charge `NoonMetrics.glass` (sans lunette, le verre bord à bord) ; éteint, `standard`.
    /// Les réglages qu’on n’a pas copiés sont perdus.
    private var glass: Binding<Bool> {
        Binding(get: { metrics.glassEdge != nil },
                set: { on in
                    metrics = on ? .glass : .standard
                })
    }

    var body: some View {
        TunerScaffold { dial } controls: { controls }
    }

    private var dial: some View {
        let model = DialRenderModel(
            state: Self.scene.state, ring: Self.scene.ring, dayNight: .symbol, isDaytime: !night,
            variant: night ? .night : .day, dayOfMonth: nil, weekday: nil,
            handsID: long ? "long" : "regular", separators: false)
        let design = NoonDesign(metrics: metrics)
        return Canvas { context, size in
            let scale = min(size.width, size.height) / 400
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            design.draw(into: &context, model: model)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Night", isOn: $night)
            Toggle("Long hands (the set shown and edited)", isOn: $long)
            Toggle(isOn: glass) { Text(verbatim: "Glass edge (no bezel)") }
            if metrics.glassEdge != nil {
                header("Glass edge")
                slider("Face radius", $metrics.faceRadius, 190...200, step: 0.5)
                slider("Edge radius", edge.radius, 185...200, step: 0.1)
                slider("Edge width", edge.width, 0.2...4, step: 0.1)
                slider("Light angle", edge.angle, -180...180, step: 1)
                slider("Peak opacity", edge.peakOpacity, 0...1, step: 0.05)
                slider("Return light", edge.returnOpacity, 0...0.6, step: 0.02)
                slider("Night dimming", edge.nightDimming, 0...1, step: 0.05)
            }

            header("Hour hand")
            handControls(hands.hour, lengthRange: 40...190)
            header("Minute hand")
            handControls(hands.minute, lengthRange: 60...195)
            header("Pivot")
            slider("Pivot radius", $metrics.pivotRadius, 1...10)
            slider("Pin radius", $metrics.pinRadius, 0...5)
            header("Dot, ring, symbol")
            slider("Dot radius", $metrics.dotRadius, 4...25)
            slider("Dot center Y", $metrics.dotCenterY, -196 ... -90, step: 0.5)
            slider("Ring radius", $metrics.ringRadius, 140...196, step: 0.5)
            slider("Ring width", $metrics.ringWidth, 0.5...6)
            slider("Night ring dimming", $metrics.nightRingDimming, 0...1, step: 0.05)
            slider("Symbol Y", $metrics.symbolY, 60...180, step: 0.5)
            header("Night hands")
            slider("Brightness", $metrics.nightHandBrightness, 0.3...1.3, step: 0.02)
            slider("Glow radius", $metrics.nightGlowRadius, 0...12)
            slider("Glow opacity", $metrics.nightGlowOpacity, 0...1, step: 0.05)

            HStack {
                Button("Copy Swift code") { copy() }
                Button("Reset") { metrics = .standard }
            }
            .padding(.top, 8)
            Text(metrics.swiftSource)
                .font(.system(size: 9, design: .monospaced))
                .textSelection(.enabled)
        }
        .font(.callout)
    }

    private func header(_ title: String) -> some View {
        TunerHeader(title)
    }

    private func handControls(_ hand: Binding<NoonMetrics.Hand>, lengthRange: ClosedRange<Double>) -> some View {
        VStack(spacing: 4) {
            slider("Length", hand.length, lengthRange, step: 0.5)
            slider("Shoulder half-width", hand.shoulderHalfWidth, 1...12)
            slider("Shoulder distance", hand.shoulderDistance, -10...60, step: 0.5)
            slider("Tail", hand.tail, 0...40, step: 0.5)
        }
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                        step: Double = 0.1) -> some View {
        TunerSlider(title, value, range, step: step)
    }

    private func copy() {
        TunerPasteboard.copy(metrics.swiftSource)
    }
}

#Preview("Noon, tuner", traits: .fixedLayout(width: 1320, height: 860)) {
    NoonTuner()
}

// MARK: - Aperçus du design dans l’app

#Preview("Noon, day") {
    previewNoon(night: false, handsID: nil)
}

#Preview("Noon, day, long hands") {
    previewNoon(night: false, handsID: "long")
}

#Preview("Noon, night") {
    previewNoon(night: true, handsID: nil)
}

#Preview("Noon, night, long hands") {
    previewNoon(night: true, handsID: "long")
}

#Preview("Noon Glass, day") {
    previewNoon(night: false, handsID: nil, designID: "noonglass00")
}

#Preview("Noon Glass, night") {
    previewNoon(night: true, handsID: nil, designID: "noonglass00")
}

@MainActor
private func previewNoon(night: Bool, handsID: String?, designID: String = "noon00") -> some View {
    let place = PlaceRecord.greenwich
    let input = ClockInput(instant: .now, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                           timeZone: place.timeZone ?? .gmt, timeType: .trueSolar)
    let state = ClockCalculator.state(for: input)
    let ring = SkyRingCalculator.ring(for: state, input: input,
                                      config: SkyRingConfig(visibility: .always), isExploring: false)
    return DialView(state: state, ring: ring, dayNight: night ? .background : .symbol,
                    handsID: handsID, designID: designID)
        .environment(\.dialPhase, night ? .night : .day)
        .padding(24)
        .frame(width: 480, height: 480)
        .background(Palette.pageBackground)
}
#endif
