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
        let is24 = input.cycleHours == .twentyFour
        // Zéro « switching » (latin de 12 h) : l’anneau ne montre que ce qui est d’actualité,
        // l’heure dorée tant que le Soleil est levé, les crépuscules tant qu’il est couché.
        let isSunUp = (state.tau ?? 0) < 12
        let switching = isLatin && !is24 && input.resolvedZeroPosition == .switching
        let decl = state.declRad
        let h0 = state.h0
        let shiftSeconds = floorMod(state.trueSeconds - state.shownSeconds + 43_200, 86_400) - 43_200
        let shift = isLatin ? 0 : shiftSeconds / 60
        let shownMin = state.shownSeconds / 60

        // Cadran de 12 h : demi-jour affiché (matin ou soir) et rotation du latin.
        let morning: Bool
        if isLatin, let tau = state.tau {
            morning = tau >= 18 || tau < 6
        } else {
            morning = shownMin < 720
        }
        let originDeg = Int(state.originDeg)
        let rot = isLatin ? (originDeg + 180) % 360 : originDeg

        // Mode « near ». Côté nuit, la limite est le réglage « Night begins at ». Côté jour,
        // le dernier indice est l’heure dorée (+6°) si elle est affichée, sinon l’horizon
        // (aube ou crépuscule civil). Matin : de 30 min avant la limite de nuit jusqu’au dernier
        // indice. Soir : de 30 min avant le premier indice jusqu’à la limite de nuit.
        // Cadran de 24 h : les deux fenêtres existent ; seule celle où l’on se trouve est affichée.
        let nightEdgeDeg = input.night.thresholdDeg
        let dayEdgeDeg = options.showGoldenHour ? SolarConstants.goldenMaxDeg : SolarConstants.horizonDeg
        let hNight = SolarGeometry.hourAngleDeg(altDeg: nightEdgeDeg, latDeg: lat, declRad: decl)
        let hDay = SolarGeometry.hourAngleDeg(altDeg: dayEdgeDeg, latDeg: lat, declRad: decl)
        func edges(morning: Bool) -> (lo: Double, hi: Double) {
            morning
                ? (720 - 4 * hNight - windowLeadMin, 720 - 4 * hDay)
                : (720 + 4 * hDay - windowLeadMin, 720 + 4 * hNight)
        }
        let trueNow = state.trueSeconds / 60
        let candidates = is24 ? [edges(morning: true), edges(morning: false)] : [edges(morning: morning)]
        let active = candidates.first { trueNow >= $0.lo && trueNow <= $0.hi }
        guard ringMode == .always || active != nil else { return .empty }
        let window = active ?? candidates[0]

        var zones = [SkyZone?](repeating: nil, count: 360)
        for k in 0..<360 {
            let tm: Double
            let slot: Int
            if is24 {
                // Un degré = 4 min d’échelle affichée (solaire) ou 1/15 d’heure latine.
                tm = isLatin
                    ? LatinHours.trueMin(tau: (Double(k) + 0.5) / 15, h0: h0)
                    : 4 * Double(k) + 2 + shift
                slot = (k + originDeg) % 360
            } else {
                if isLatin {
                    let tau = floorMod((morning ? 0 : 12) + (Double(k) + 0.5) / 30 - 6, 24)
                    tm = LatinHours.trueMin(tau: tau, h0: h0)
                } else {
                    tm = (morning ? 0 : 720) + 2 * Double(k) + 1 + shift
                }
                slot = (k + rot) % 360
            }
            if ringMode == .always || (tm >= window.lo && tm <= window.hi) {
                let zone = SkyZones.zone(trueMin: tm, latDeg: lat, declRad: decl, night: input.night)
                let hidden = zone == .day
                    || (zone == .night && !options.showNight)
                    || (zone == .gold && !options.showGoldenHour)
                    || (switching && (isSunUp ? zone != .gold : zone == .gold))
                zones[slot] = hidden ? nil : zone
            }
        }
        return SkyRing(zones: zones)
    }
}
