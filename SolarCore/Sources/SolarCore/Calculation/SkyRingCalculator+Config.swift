//
//  SkyRingCalculator+Config.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation

extension SkyRingCalculator {
    /// Anneau du ciel selon une configuration de cadran. Contenu seulement (l’opacité du fondu
    /// vient de `SkyRingOpacity`).
    /// - *Always* : les 24 h (cadran de 24 h), le demi-tour affiché (solaire de 12 h : matin avant
    ///   midi affiché, soir après) ou la phase en cours (latin de 12 h : le jour, du lever au coucher,
    ///   donc les deux heures dorées ; la nuit, du coucher au lever, donc les deux crépuscules).
    /// - *Near twilight* : seulement la zone de transition dont la fenêtre de fondu contient l’instant.
    /// - En exploration (lieu exploré, date ou heure fixées), l’anneau se comporte comme *Always*,
    ///   même avec *Never* : il sert à comparer des lieux et des moments.
    public static func ring(for state: ClockState, input: ClockInput,
                            config: SkyRingConfig, isExploring: Bool) -> SkyRing {
        let visibility: RingVisibility = isExploring ? .always : config.visibility
        guard let lat = input.latitudeDeg, visibility != .never else { return .empty }
        let transitions = SkyTransitions.transitions(latDeg: lat, declRad: state.declRad, config: config)
        guard !transitions.isEmpty else { return .empty }

        let always = visibility == .always
        var active: [SkyTransition] = []
        if !always {
            let nowMin = floorMod(state.trueSeconds, 86_400) / 60
            active = transitions.filter { $0.contains(nowMin, margin: config.transitionDuration.minutes) }
            guard !active.isEmpty else { return .empty }
        }

        let isLatin = state.effectiveStyle != .solar
        let is24 = input.cycleHours == .twentyFour
        let decl = state.declRad
        let h0 = state.h0
        let shiftSeconds = floorMod(state.trueSeconds - state.shownSeconds + 43_200, 86_400) - 43_200
        let shift = isLatin ? 0 : shiftSeconds / 60
        let shownMin = state.shownSeconds / 60

        // Solaire de 12 h : demi-tour affiché, d’après l’heure affichée.
        let morning = shownMin < 720
        // Latin de 12 h : phase en cours, jour (heures 0 à 12) ou nuit (12 à 24).
        let latinStart: Double = (state.tau ?? 0) < 12 ? 0 : 12
        let originDeg = Int(state.originDeg)

        var zones = [SkyZone?](repeating: nil, count: 360)
        for k in 0..<360 {
            let tm: Double
            if is24 {
                tm = isLatin
                    ? LatinHours.trueMin(tau: (Double(k) + 0.5) / 15, h0: h0)
                    : 4 * Double(k) + 2 + shift
            } else if isLatin {
                tm = LatinHours.trueMin(tau: latinStart + (Double(k) + 0.5) / 30, h0: h0)
            } else {
                tm = (morning ? 0 : 720) + 2 * Double(k) + 1 + shift
            }
            if !always && !SkyTransitions.contains(active, timeOfDay: tm) { continue }
            let zone = SkyZones.zone(trueMin: tm, latDeg: lat, declRad: decl)
            guard config.shows(zone) else { continue }
            zones[(k + originDeg) % 360] = zone
        }
        return SkyRing(zones: zones)
    }
}
