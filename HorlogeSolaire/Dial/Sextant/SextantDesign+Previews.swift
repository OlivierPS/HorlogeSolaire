//
//  SextantDesign+Previews.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 01.01.2027.
//

import SwiftUI
import SolarCore

/// Aperçus de Sextant : les deux lunettes, le jour et la nuit, sur l’heure solaire vraie de Greenwich. Le design est dessiné
/// directement (sans `DialView`) pour choisir la variante à voir.
@MainActor
private func sextantPreview(_ bezel: SextantDesign.Bezel, _ variant: DialVariant, numericSeconds: Bool = false,
                            showsDate: Bool = true) -> some View {
    let place = PlaceRecord.greenwich
    let input = ClockInput(instant: .now, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                           timeZone: place.timeZone ?? .gmt, timeType: .trueSolar)
    let state = ClockCalculator.state(for: input)
    let ring = SkyRingCalculator.ring(for: state, input: input,
                                      config: SkyRingConfig(visibility: .always), isExploring: false)
    let model = DialRenderModel(state: state, ring: ring, dayNight: .symbol, isDaytime: variant == .day,
                                variant: variant, dayOfMonth: showsDate ? 28 : nil, weekday: showsDate ? 4 : nil, handsID: nil, separators: false,
                                numericSeconds: numericSeconds)
    let design = SextantDesign(bezel: bezel)
    // La trotteuse est une vue à part ; à 32 secondes (192°).
    return ZStack {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 400
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            design.draw(into: &context, model: model)
        }
        SecondHandView(date: Date(timeIntervalSince1970: 32), color: design.secondHandColor(variant: variant),
                       shape: design.secondHandShape(variant: variant))
    }
    .aspectRatio(1, contentMode: .fit)
    .padding(24)
    .frame(width: 480, height: 480)
    .background(Palette.pageBackground)
}

#Preview("Sextant Steel, day") {
    sextantPreview(.steel, .day)
}

#Preview("Sextant Steel, night") {
    sextantPreview(.steel, .night)
}

#Preview("Sextant Gold, day") {
    sextantPreview(.gold, .day)
}

#Preview("Sextant Gold, night") {
    sextantPreview(.gold, .night)
}

#Preview("Sextant Steel, seconds") {
    sextantPreview(.steel, .day, numericSeconds: true)
}

#Preview("Sextant Steel, time digits") {
    sextantPreview(.steel, .day, numericSeconds: true, showsDate: false)
}
