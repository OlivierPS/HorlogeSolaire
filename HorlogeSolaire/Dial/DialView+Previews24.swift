//
//  DialView+Previews24.swift
//  HorlogeSolaire
//

import SwiftUI
import SolarCore

#Preview("Solar 24 h, 00 at bottom") {
    preview24(.trueSolar, layout: DialLayout(cycleHours: .twentyFour))
}

#Preview("Solar 24 h, 00 at top") {
    preview24(.trueSolar, layout: DialLayout(cycleHours: .twentyFour, zeroPosition: .top))
}

#Preview("Solar 24 h, two hands") {
    preview24(.trueSolar, layout: DialLayout(cycleHours: .twentyFour, minuteHand: true))
}

#Preview("Solar 24 h, two hands, no emphasis") {
    makeDial(.trueSolar, layout: DialLayout(cycleHours: .twentyFour, minuteHand: true),
             metrics: TickMetrics(twoHandsNumerals: .none))
        .padding(24)
        .frame(width: 480, height: 480)
        .background(Palette.pageBackground)
}

#Preview("Latin 24 h") {
    preview24(.latin, layout: DialLayout(cycleHours: .twentyFour))
}

#Preview("Latin 12 h, zero at top") {
    preview24(.latin, layout: DialLayout(zeroPosition: .top))
}

#Preview("Tick width, 24 h") {
    TickWidthTuner()
}

/// Réglage visuel de la largeur des repères d’heure d’un cadran de 24 h (`TickMetrics.hourWidth24`).
private struct TickWidthTuner: View {
    @State private var width = TickMetrics.standard.hourWidth24
    @State private var timeType = TimeType.trueSolar

    var body: some View {
        VStack(spacing: 12) {
            makeDial(timeType, layout: DialLayout(cycleHours: .twentyFour),
                     metrics: TickMetrics(hourWidth24: width))
                .frame(width: 440, height: 440)
            Picker("Dial", selection: $timeType) {
                Text("Solar").tag(TimeType.trueSolar)
                Text("Latin").tag(TimeType.latin)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            HStack {
                Text("Hour tick width")
                Slider(value: $width, in: 0.5...8, step: 0.25)
                Text(String(format: "%.2f", width))
                    .monospacedDigit()
                    .frame(width: 44, alignment: .trailing)
            }
        }
        .padding(24)
        .frame(width: 520)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
    }
}

@MainActor
private func preview24(_ timeType: TimeType, layout: DialLayout) -> some View {
    makeDial(timeType, layout: layout)
        .padding(24)
        .frame(width: 480, height: 480)
        .background(Palette.pageBackground)
}

@MainActor
private func makeDial(_ timeType: TimeType, layout: DialLayout,
                      metrics: TickMetrics = .standard) -> DialView {
    let place = PlaceRecord.greenwich
    let input = ClockInput(instant: .now, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                           timeZone: place.timeZone ?? .gmt, timeType: timeType, layout: layout)
    let state = ClockCalculator.state(for: input)
    let ring = SkyRingCalculator.ring(for: state, input: input,
                                      config: SkyRingConfig(visibility: .always), isExploring: false)
    let isLatin = timeType == .latin
    return DialView(state: state, ring: ring, dayNight: .symbol,
                    dayOfMonth: isLatin ? nil : ClockCalculator.dayOfMonth(for: state, input: input),
                    weekday: isLatin ? nil : ClockCalculator.weekday(for: state, input: input),
                    tickMetrics: metrics)
}
