import Foundation

public enum SkyRingCalculator {
    /// L’anneau paraît 30 min avant le premier indice visible du mode « near ».
    private static let windowLeadMin = 30.0

    public static func ring(for state: ClockState, input: ClockInput,
                            mode: RingMode, dateIsFixed: Bool,
                            options: RingOptions = RingOptions()) -> SkyRing {
        guard let lat = input.latitudeDeg else { return .empty }
        let ringMode: RingMode = dateIsFixed ? .always : mode
        guard ringMode != .off else { return .empty }

        let isLatin = state.effectiveStyle != .solar
        let decl = state.declRad
        let h0 = state.h0
        let shiftSeconds = floorMod(state.trueSeconds - state.shownSeconds + 43_200, 86_400) - 43_200
        let shift = isLatin ? 0 : shiftSeconds / 60
        let shownMin = state.shownSeconds / 60

        let morning: Bool
        if isLatin, let tau = state.tau {
            morning = tau >= 18 || tau < 6
        } else {
            morning = shownMin < 720
        }
        let rot = isLatin ? (input.latinNoon == .top ? 0 : 180) : 0

        // Mode « near ». Côté nuit, la limite est le réglage « Night begins at ». Côté jour,
        // le dernier indice est l’heure dorée (+6°) si elle est affichée, sinon l’horizon
        // (aube ou crépuscule civil). Matin : de 30 min avant la limite de nuit jusqu’au dernier
        // indice. Soir : de 30 min avant le premier indice jusqu’à la limite de nuit.
        let nightEdgeDeg = input.night.thresholdDeg
        let dayEdgeDeg = options.showGoldenHour ? SolarConstants.goldenMaxDeg : SolarConstants.horizonDeg
        let hNight = SolarGeometry.hourAngleDeg(altDeg: nightEdgeDeg, latDeg: lat, declRad: decl)
        let hDay = SolarGeometry.hourAngleDeg(altDeg: dayEdgeDeg, latDeg: lat, declRad: decl)
        let w0 = morning ? 720 - 4 * hNight - windowLeadMin : 720 + 4 * hDay - windowLeadMin
        let w1 = morning ? 720 - 4 * hDay : 720 + 4 * hNight
        let trueNow = state.trueSeconds / 60
        guard ringMode == .always || (trueNow >= w0 && trueNow <= w1) else { return .empty }

        var zones = [SkyZone?](repeating: nil, count: 360)
        for k in 0..<360 {
            let tm: Double
            if isLatin {
                let tau = floorMod((morning ? 0 : 12) + (Double(k) + 0.5) / 30 - 6, 24)
                tm = LatinHours.trueMin(tau: tau, h0: h0)
            } else {
                tm = (morning ? 0 : 720) + 2 * Double(k) + 1 + shift
            }
            if ringMode == .always || (tm >= w0 && tm <= w1) {
                let zone = SkyZones.zone(trueMin: tm, latDeg: lat, declRad: decl, night: input.night)
                let hidden = zone == .day
                    || (zone == .night && !options.showNight)
                    || (zone == .gold && !options.showGoldenHour)
                zones[(k + rot) % 360] = hidden ? nil : zone
            }
        }
        return SkyRing(zones: zones)
    }
}
