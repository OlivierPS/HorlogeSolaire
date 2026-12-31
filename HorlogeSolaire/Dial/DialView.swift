//
//  DialView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

struct DialView: View {
    let state: ClockState
    let ring: SkyRing
    let dayNight: DayNightStyle
    /// Le jeu d’aiguilles (`ClockSlot.handsID`) ; nil : celui du design.
    var handsID: String? = nil
    var secondHand: SecondHandMode = .hidden
    var dayOfMonth: Int? = nil
    var weekday: Int? = nil
    var tickMetrics: TickMetrics = .standard
    /// Le design, par son identifiant (`ClockSlot.designID`) ; un identifiant inconnu donne le design par défaut.
    var designID: String = ClockSlot.defaultDesignID
    /// Phase jour/nuit choisie par l’utilisateur (« Night starts at »), transmise par l’environnement.
    /// Nil : le lever et le coucher (`state.isDaytime`).
    @Environment(\.dialPhase) private var phase
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        let isDaytime = phase?.isDay ?? state.isDaytime
        let design = DialDesignCatalog.design(id: designID)
        // Le design résout le thème une seule fois : le dessin et la trotteuse (acier bleui) le partagent.
        let model = DialRenderModel(
            state: state, ring: ring, dayNight: dayNight, isDaytime: isDaytime,
            theme: design.theme(dayNight: dayNight, isDaytime: isDaytime),
            dayOfMonth: dayOfMonth, weekday: weekday, handsID: handsID,
            tickMetrics: tickMetrics, separators: differentiateWithoutColor)
        let theme = model.theme
        ZStack {
            Canvas { context, size in
                let scale = min(size.width, size.height) / 400
                context.translateBy(x: size.width / 2, y: size.height / 2)
                context.scaleBy(x: scale, y: scale)
                design.draw(into: &context, model: model)
            }
            switch secondHand {
            case .hidden: EmptyView()
            case .frozen: SecondHandView(date: nil, color: theme.secondHand)
            case let .live(date): SecondHandView(date: date, color: theme.secondHand)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

#Preview("Dauphine, gold") {
    previewDial(.trueSolar, hands: .dauphine)
}

#Preview("Breguet, gold") {
    previewDial(.trueSolar, hands: .breguet)
}

#Preview("Breguet, silver (legal)") {
    previewDial(.legal, hands: .breguet)
}

@MainActor
private func previewDial(_ timeType: TimeType, hands: HandStyle) -> some View {
    let place = PlaceRecord.greenwich
    let input = ClockInput(instant: .now, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                           timeZone: place.timeZone ?? .gmt, timeType: timeType)
    let state = ClockCalculator.state(for: input)
    let ring = SkyRingCalculator.ring(for: state, input: input,
                                      config: SkyRingConfig(visibility: .always), isExploring: false)
    return DialView(state: state, ring: ring, dayNight: .symbol, handsID: hands.rawValue,
                    dayOfMonth: ClockCalculator.dayOfMonth(for: state, input: input),
                    weekday: ClockCalculator.weekday(for: state, input: input))
        .padding(24)
        .frame(width: 480, height: 480)
        .background(Palette.pageBackground)
}
