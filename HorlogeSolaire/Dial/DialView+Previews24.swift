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

#Preview("Latin 24 h") {
    preview24(.latin, layout: DialLayout(cycleHours: .twentyFour))
}

#Preview("Latin 12 h, zero at top") {
    preview24(.latin, layout: DialLayout(zeroPosition: .top))
}

@MainActor
private func preview24(_ dial: DialKind, layout: DialLayout) -> some View {
    let place = PlaceRecord.greenwich
    let input = ClockInput(instant: .now, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                           timeZone: place.timeZone ?? .gmt, dial: dial, layout: layout)
    let state = ClockCalculator.state(for: input)
    let ring = SkyRingCalculator.ring(for: state, input: input, mode: .always, dateIsFixed: false)
    let isLatin = dial == .latin
    return DialView(state: state, ring: ring, dayNight: .symbol,
                    dayOfMonth: isLatin ? nil : ClockCalculator.dayOfMonth(for: state, input: input),
                    weekday: isLatin ? nil : ClockCalculator.weekday(for: state, input: input))
        .padding(24)
        .frame(width: 480, height: 480)
        .background(Palette.pageBackground)
}
