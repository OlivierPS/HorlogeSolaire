//
//  ClassicTuner.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

#if DEBUG
import SwiftUI
import SolarCore

/// Les mises en page que l’outil montre : chacune fait voir d’autres familles d’index et d’autres chiffres.
private enum TunerScene: String, CaseIterable, Identifiable {
    case solar12 = "Solar 12 h"
    case solar24 = "Solar 24 h"
    case solar24Two = "Solar 24 h, two hands"
    case latin12 = "Latin 12 h"
    case latin24 = "Latin 24 h"

    var id: String { rawValue }
    var isLatin: Bool { self == .latin12 || self == .latin24 }
    var timeType: TimeType { isLatin ? .latin : .trueSolar }
    var layout: DialLayout {
        switch self {
        case .solar12, .latin12: DialLayout(cycleHours: .twelve)
        case .solar24, .latin24: DialLayout(cycleHours: .twentyFour)
        case .solar24Two: DialLayout(cycleHours: .twentyFour, minuteHand: true)
        }
    }
}

/// Une scène fixe pour la mise en page choisie : 21 juin 2026, 10 h 10, anneau toujours visible.
private struct TunerFrame {
    let state: ClockState
    let ring: SkyRing
    let dayOfMonth: Int?
    let weekday: Int?

    init(_ scene: TunerScene) {
        let place = PlaceRecord.greenwich
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = place.timeZone ?? .gmt
        let instant = calendar.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 10, minute: 10)) ?? .now
        let input = ClockInput(instant: instant, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                               timeZone: place.timeZone ?? .gmt, timeType: scene.timeType, layout: scene.layout)
        state = ClockCalculator.state(for: input)
        ring = SkyRingCalculator.ring(for: state, input: input,
                                      config: SkyRingConfig(visibility: .always), isExploring: false)
        dayOfMonth = scene.isLatin ? nil : ClockCalculator.dayOfMonth(for: state, input: input)
        weekday = scene.isLatin ? nil : ClockCalculator.weekday(for: state, input: input)
    }
}

/// Outil de réglage à l’œil du design Classic (aperçu Xcode seulement, absent de l’app livrée). Les contrôles modifient une
/// copie de `ClassicMetrics` et des jeux d’aiguilles ; « Copy metrics code » copie le texte à coller à la place de
/// `ClassicMetrics.standard`, « Copy hands code » celui des formes des jeux, à coller dans `ClassicHandSet.standard`.
private struct ClassicTuner: View {
    @State private var metrics = ClassicMetrics.standard
    @State private var handSets = ClassicHandSet.standard
    @State private var handsID = ClassicHandSet.standard[0].id
    private let scene: TunerScene
    @State private var dark = false
    @State private var night = false

    fileprivate init(scene: TunerScene) {
        self.scene = scene
    }

    var body: some View {
        TunerScaffold { dial } controls: { controls }
    }

    private var handIndex: Int { handSets.firstIndex { $0.id == handsID } ?? 0 }

    private var dial: some View {
        let frame = TunerFrame(scene)
        let showsNight = night && !dark
        let model = DialRenderModel(
            state: frame.state, ring: frame.ring, dayNight: .symbol, isDaytime: !showsNight,
            variant: showsNight ? .night : .day, dayOfMonth: frame.dayOfMonth, weekday: frame.weekday,
            handsID: handsID, separators: false)
        let design = ClassicDesign(style: dark ? .dark : .light, hourSystem: scene.isLatin ? .latin : .normal,
                                   metrics: metrics, hands: handSets)
        return Canvas { context, size in
            let scale = min(size.width, size.height) / 400
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            design.draw(into: &context, model: model)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: scene.rawValue).font(.headline)
            Toggle(isOn: $dark) { Text(verbatim: "Dark") }
            Toggle(isOn: $night) { Text(verbatim: "Night variant (light only)") }

            TunerHeader("Hands")
            Picker(selection: $handsID) {
                ForEach(handSets) { Text(verbatim: $0.id).tag($0.id) }
            } label: { Text(verbatim: "Set") }
            .pickerStyle(.segmented)
            handControls

            TunerHeader("Bezel and face")
            TunerSlider("Bezel radius", $metrics.bezelRadius, 180...200, step: 0.5)
            TunerSlider("Rim radius", $metrics.rimRadius, 180...200, step: 0.5)
            TunerSlider("Rim width", $metrics.rimWidth, 0...6, step: 0.25)
            TunerSlider("Face radius", $metrics.faceRadius, 170...195, step: 0.5)
            TunerHeader("Rules")
            TunerSlider("Outer radius", $metrics.ruleOuterRadius, 160...190, step: 0.5)
            TunerSlider("Inner radius", $metrics.ruleInnerRadius, 150...180, step: 0.5)
            TunerSlider("Width", $metrics.ruleWidth, 0.2...3, step: 0.1)
            Toggle(isOn: $metrics.showsRulesOn24Hour) { Text(verbatim: "Rules on 24 h") }
            TunerHeader("Sky ring")
            TunerSlider("Radius", $metrics.ringRadius, 150...185, step: 0.5)
            TunerSlider("Width", $metrics.ringWidth, 2...20, step: 0.5)

            TunerHeader("Indexes")
            TunerSlider("Outer radius", $metrics.tickOuterRadius, 160...190, step: 0.5)
            indexControls("Hour, 12 h", $metrics.hour12)
            indexControls("Hour, 24 h", $metrics.hour24)
            indexControls("5 minutes", $metrics.fiveMinute)
            indexControls("Half hour", $metrics.half)
            indexControls("Minute", $metrics.minute)

            TunerHeader("Numerals")
            TunerSlider("Latin radius, 12 h", $metrics.numeralRadius12, 90...150, step: 0.5)
            TunerSlider("Latin radius, 24 h", $metrics.numeralRadius24, 90...150, step: 0.5)
            TunerSlider("Latin size, 12 h", $metrics.numeralSize12, 8...30, step: 0.5)
            TunerSlider("Latin size, 24 h day", $metrics.numeralSizeDay24, 6...24, step: 0.5)
            TunerSlider("Latin size, 24 h night", $metrics.numeralSizeNight24, 6...24, step: 0.5)
            TunerSlider("Hours radius", $metrics.hourNumeralRadius, 90...150, step: 0.5)
            TunerSlider("Hours major size", $metrics.hourNumeralMajorSize, 6...24, step: 0.5)
            TunerSlider("Hours minor size", $metrics.hourNumeralMinorSize, 6...24, step: 0.5)
            TunerSlider("Hours flat size", $metrics.hourNumeralFlatSize, 6...24, step: 0.5)
            emphasisPicker("One hand", $metrics.oneHandNumerals)
            emphasisPicker("Two hands", $metrics.twoHandsNumerals)

            TunerHeader("Date windows")
            TunerSlider("Date x", rect(\.dateWindow, \.origin.x), 40...160, step: 0.5)
            TunerSlider("Date y", rect(\.dateWindow, \.origin.y), -30...0, step: 0.5)
            TunerSlider("Date width", rect(\.dateWindow, \.size.width), 20...70, step: 0.5)
            TunerSlider("Date height", rect(\.dateWindow, \.size.height), 12...40, step: 0.5)
            TunerSlider("Weekday x", rect(\.weekdayWindow, \.origin.x), 20...130, step: 0.5)
            TunerSlider("Weekday y", rect(\.weekdayWindow, \.origin.y), -30...0, step: 0.5)
            TunerSlider("Weekday width", rect(\.weekdayWindow, \.size.width), 20...70, step: 0.5)
            TunerSlider("Weekday height", rect(\.weekdayWindow, \.size.height), 12...40, step: 0.5)
            TunerSlider("Corner radius", $metrics.windowCornerRadius, 0...8, step: 0.25)
            TunerSlider("Date font", $metrics.dateFontSize, 8...30, step: 0.5)
            TunerSlider("Weekday font", $metrics.weekdayFontSize, 8...30, step: 0.5)
            TunerSlider("Top shadow", $metrics.windowTopDepth, 0...14, step: 0.5)
            TunerSlider("Left shadow", $metrics.windowLeftDepth, 0...14, step: 0.5)
            TunerSlider("Lip", $metrics.windowLip, 0...3, step: 0.1)

            TunerHeader("Symbol and pivot")
            TunerSlider("Symbol Y", $metrics.symbolY, 60...140, step: 0.5)
            TunerSlider("Pivot radius", $metrics.pivotRadius, 1...14, step: 0.25)
            TunerSlider("Pin radius", $metrics.pinRadius, 0...8, step: 0.25)

            HStack {
                Button { TunerPasteboard.copy(metrics.swiftSource) } label: { Text(verbatim: "Copy metrics code") }
                Button { TunerPasteboard.copy(ClassicHandSet.swiftSource(handSets)) } label: { Text(verbatim: "Copy hands code") }
                Button {
                    metrics = .standard
                    handSets = ClassicHandSet.standard
                } label: { Text(verbatim: "Reset") }
            }
            .padding(.top, 8)
            Text(verbatim: metrics.swiftSource)
                .font(.system(size: 9, design: .monospaced))
                .textSelection(.enabled)
        }
        .font(.callout)
    }

    // MARK: Contrôles

    private func indexControls(_ title: String, _ index: Binding<ClassicMetrics.Index>) -> some View {
        VStack(spacing: 4) {
            TunerSlider(title + ": inner radius", index.innerRadius, 100...178, step: 0.5)
            TunerSlider(title + ": width", index.width, 0.3...8, step: 0.1)
        }
    }

    private func emphasisPicker(_ title: String, _ value: Binding<NumeralEmphasis>) -> some View {
        Picker(selection: value) {
            Text(verbatim: "None").tag(NumeralEmphasis.none)
            Text(verbatim: "Every 3 hours").tag(NumeralEmphasis.everyThreeHours)
            Text(verbatim: "Even hours").tag(NumeralEmphasis.evenHours)
        } label: { Text(verbatim: title) }
    }

    /// Une coordonnée d’un rectangle de `ClassicMetrics`, en `Double`.
    private func rect(_ rect: WritableKeyPath<ClassicMetrics, CGRect>,
                      _ part: WritableKeyPath<CGRect, CGFloat>) -> Binding<Double> {
        Binding(get: { Double(metrics[keyPath: rect][keyPath: part]) },
                set: { metrics[keyPath: rect][keyPath: part] = CGFloat($0) })
    }

    @ViewBuilder private var handControls: some View {
        switch handSets[handIndex].shape {
        case .dauphine:
            TunerHeader("Hour hand")
            dauphineControls(dauphine(hour: true), lengthRange: 40...150)
            TunerHeader("Minute hand")
            dauphineControls(dauphine(hour: false), lengthRange: 60...175)
        case .breguet:
            TunerHeader("Hour hand")
            breguetControls(breguet(hour: true), lengthRange: 40...150)
            TunerHeader("Minute hand")
            breguetControls(breguet(hour: false), lengthRange: 60...175)
        }
    }

    private func dauphineControls(_ hand: Binding<DauphineHand>, lengthRange: ClosedRange<Double>) -> some View {
        VStack(spacing: 4) {
            TunerSlider("Length", hand.tip, lengthRange, step: 0.5)
            TunerSlider("Shoulder half-width", hand.shoulderHalfWidth, 1...12)
            TunerSlider("Shoulder distance", hand.shoulderDistance, 5...80, step: 0.5)
            TunerSlider("Tail", hand.tail, 0...40, step: 0.5)
        }
    }

    private func breguetControls(_ hand: Binding<BreguetHand>, lengthRange: ClosedRange<Double>) -> some View {
        VStack(spacing: 4) {
            TunerSlider("Length (tip)", Binding(get: { -hand.wrappedValue.tipY }, set: { hand.wrappedValue.tipY = -$0 }),
                        lengthRange, step: 0.5)
            TunerSlider("Ring Y", Binding(get: { -hand.wrappedValue.ringY }, set: { hand.wrappedValue.ringY = -$0 }),
                        20...160, step: 0.5)
            TunerSlider("Ring radius", hand.ringR, 2...14, step: 0.25)
            TunerSlider("Ring width", hand.ringW, 0.5...6, step: 0.1)
            TunerSlider("Tip width", hand.tipW, 0.3...5, step: 0.1)
            TunerSlider("Stem base", hand.base, 0.5...8, step: 0.1)
            TunerSlider("Stem neck", hand.neck, 0.5...6, step: 0.1)
            TunerSlider("Tail", hand.tail, 0...40, step: 0.5)
        }
    }

    private func dauphine(hour: Bool) -> Binding<DauphineHand> {
        Binding(
            get: {
                if case let .dauphine(h, m) = handSets[handIndex].shape { return hour ? h : m }
                return DauphineHand(tip: 0, shoulderHalfWidth: 0, shoulderDistance: 0, tail: 0)
            },
            set: { new in
                guard case let .dauphine(h, m) = handSets[handIndex].shape else { return }
                handSets[handIndex].shape = hour ? .dauphine(hour: new, minute: m) : .dauphine(hour: h, minute: new)
            })
    }

    private func breguet(hour: Bool) -> Binding<BreguetHand> {
        Binding(
            get: {
                if case let .breguet(h, m) = handSets[handIndex].shape { return hour ? h : m }
                return BreguetHand(tail: 0, base: 0, neck: 0, ringY: 0, ringR: 0, ringW: 0, tipW: 0, tipY: 0)
            },
            set: { new in
                guard case let .breguet(h, m) = handSets[handIndex].shape else { return }
                handSets[handIndex].shape = hour ? .breguet(hour: new, minute: m) : .breguet(hour: h, minute: new)
            })
    }
}

// MARK: - Le code Swift à coller

private extension ClassicMetrics {
    /// `ClassicMetrics.standard` avec les valeurs de l’outil, dans l’ordre des propriétés.
    var swiftSource: String {
        func n(_ value: Double) -> String { tunerNumber(value) }
        func index(_ i: Index) -> String { "Index(innerRadius: \(n(i.innerRadius)), width: \(n(i.width)))" }
        func rect(_ r: CGRect) -> String {
            "CGRect(x: \(n(Double(r.minX))), y: \(n(Double(r.minY))), width: \(n(Double(r.width))), height: \(n(Double(r.height))))"
        }
        func emphasis(_ e: NumeralEmphasis) -> String {
            switch e {
            case .none: return ".none"
            case .everyThreeHours: return ".everyThreeHours"
            case .evenHours: return ".evenHours"
            }
        }
        let lines = [
            "    static let standard = ClassicMetrics(",
            "        bezelRadius: \(n(bezelRadius)), rimRadius: \(n(rimRadius)), rimWidth: \(n(rimWidth)), faceRadius: \(n(faceRadius)),",
            "        ruleOuterRadius: \(n(ruleOuterRadius)), ruleInnerRadius: \(n(ruleInnerRadius)), ruleWidth: \(n(ruleWidth)),",
            "        showsRulesOn24Hour: \(showsRulesOn24Hour),",
            "        ringRadius: \(n(ringRadius)), ringWidth: \(n(ringWidth)),",
            "        tickOuterRadius: \(n(tickOuterRadius)),",
            "        hour12: \(index(hour12)),",
            "        hour24: \(index(hour24)),",
            "        fiveMinute: \(index(fiveMinute)),",
            "        half: \(index(half)),",
            "        minute: \(index(minute)),",
            "        numeralRadius12: \(n(numeralRadius12)), numeralRadius24: \(n(numeralRadius24)),",
            "        numeralSize12: \(n(numeralSize12)), numeralSizeDay24: \(n(numeralSizeDay24)), numeralSizeNight24: \(n(numeralSizeNight24)),",
            "        hourNumeralRadius: \(n(hourNumeralRadius)), hourNumeralMajorSize: \(n(hourNumeralMajorSize)),",
            "        hourNumeralMinorSize: \(n(hourNumeralMinorSize)), hourNumeralFlatSize: \(n(hourNumeralFlatSize)),",
            "        oneHandNumerals: \(emphasis(oneHandNumerals)), twoHandsNumerals: \(emphasis(twoHandsNumerals)),",
            "        dateWindow: \(rect(dateWindow)),",
            "        weekdayWindow: \(rect(weekdayWindow)),",
            "        windowCornerRadius: \(n(windowCornerRadius)), dateFontSize: \(n(dateFontSize)), weekdayFontSize: \(n(weekdayFontSize)),",
            "        windowTopDepth: \(n(windowTopDepth)), windowLeftDepth: \(n(windowLeftDepth)), windowLip: \(n(windowLip)),",
            "        symbolY: \(n(symbolY)), pivotRadius: \(n(pivotRadius)), pinRadius: \(n(pinRadius)))"
        ]
        return lines.joined(separator: "\n")
    }
}

private extension ClassicHandSet {
    /// Les formes des jeux, une par jeu, à coller à leur place dans `ClassicHandSet.standard`.
    static func swiftSource(_ sets: [ClassicHandSet]) -> String {
        func n(_ value: Double) -> String { tunerNumber(value) }
        func dauphine(_ h: DauphineHand) -> String {
            "DauphineHand(tip: \(n(h.tip)), shoulderHalfWidth: \(n(h.shoulderHalfWidth)), "
            + "shoulderDistance: \(n(h.shoulderDistance)), tail: \(n(h.tail)))"
        }
        func breguet(_ h: BreguetHand) -> String {
            "BreguetHand(tail: \(n(h.tail)), base: \(n(h.base)), neck: \(n(h.neck)), ringY: \(n(h.ringY)), ringR: \(n(h.ringR)), "
            + "ringW: \(n(h.ringW)), tipW: \(n(h.tipW)), tipY: \(n(h.tipY)))"
        }
        return sets.map { set in
            switch set.shape {
            case let .dauphine(hour, minute):
                return "// \(set.id)\nshape: .dauphine(hour: \(dauphine(hour)),\n                 minute: \(dauphine(minute)))"
            case let .breguet(hour, minute):
                return "// \(set.id)\nshape: .breguet(hour: \(breguet(hour)),\n                minute: \(breguet(minute)))"
            }
        }
        .joined(separator: "\n\n")
    }
}

#Preview("Classic, tuner, solar 12 h", traits: .fixedLayout(width: 1320, height: 860)) {
    ClassicTuner(scene: .solar12)
}

#Preview("Classic, tuner, solar 24 h", traits: .fixedLayout(width: 1320, height: 860)) {
    ClassicTuner(scene: .solar24)
}

#Preview("Classic, tuner, solar 24 h, two hands", traits: .fixedLayout(width: 1320, height: 860)) {
    ClassicTuner(scene: .solar24Two)
}

#Preview("Classic, tuner, latin 12 h", traits: .fixedLayout(width: 1320, height: 860)) {
    ClassicTuner(scene: .latin12)
}

#Preview("Classic, tuner, latin 24 h", traits: .fixedLayout(width: 1320, height: 860)) {
    ClassicTuner(scene: .latin24)
}
#endif
