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

#Preview("Latin 24 h") {
    preview24(.latin, layout: DialLayout(cycleHours: .twentyFour))
}

#Preview("Latin 12 h, zero at top") {
    preview24(.latin, layout: DialLayout(zeroPosition: .top))
}

@MainActor
private func preview24(_ timeType: TimeType, layout: DialLayout) -> some View {
    makeDial(timeType, layout: layout)
        .padding(24)
        .frame(width: 480, height: 480)
        .background(Palette.pageBackground)
}

@MainActor
private func makeDial(_ timeType: TimeType, layout: DialLayout) -> DialView {
    let place = PlaceRecord.greenwich
    let input = ClockInput(instant: .now, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                           timeZone: place.timeZone ?? .gmt, timeType: timeType, layout: layout)
    let state = ClockCalculator.state(for: input)
    let ring = SkyRingCalculator.ring(for: state, input: input,
                                      config: SkyRingConfig(visibility: .always), isExploring: false)
    let isLatin = timeType == .latin
    return DialView(state: state, ring: ring, dayNight: .symbol,
                    dayOfMonth: isLatin ? nil : ClockCalculator.dayOfMonth(for: state, input: input),
                    weekday: isLatin ? nil : ClockCalculator.weekday(for: state, input: input))
}
