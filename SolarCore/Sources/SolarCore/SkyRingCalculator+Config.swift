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
    /// - *Always* : les 24 h (cadran de 24 h) ou le demi-tour affiché (cadran de 12 h : matin avant
    ///   midi affiché, soir après).
    /// - *Near twilight* : seulement la zone de transition dont la fenêtre de fondu contient l’instant.
    /// - En exploration (lieu exploré, date ou heure fixées), l’anneau se comporte comme *Always*,
    ///   même avec *Never* : il sert à comparer des lieux et des moments.
    /// - Zéro « Switching » : heures dorées seules le jour, crépuscules seuls la nuit.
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
            active = transitions.filter { $0.contains(nowMin, margin: config.fade.minutes) }
            guard !active.isEmpty else { return .empty }
        }

        let isLatin = state.effectiveStyle != .solar
        let is24 = input.cycleHours == .twentyFour
        let isSunUp = (state.tau ?? 0) < 12
        let switching = isLatin && !is24 && input.resolvedZeroPosition == .switching
        let decl = state.declRad
        let h0 = state.h0
        let shiftSeconds = floorMod(state.trueSeconds - state.shownSeconds + 43_200, 86_400) - 43_200
        let shift = isLatin ? 0 : shiftSeconds / 60
        let shownMin = state.shownSeconds / 60

        // Cadran de 12 h : demi-tour affiché, d’après l’heure affichée (solaire) ou l’heure latine.
        let morning: Bool
        if isLatin, let tau = state.tau {
            morning = tau >= 18 || tau < 6
        } else {
            morning = shownMin < 720
        }
        let originDeg = Int(state.originDeg)
        let rot = isLatin ? (originDeg + 180) % 360 : originDeg

        var zones = [SkyZone?](repeating: nil, count: 360)
        for k in 0..<360 {
            let tm: Double
            let slot: Int
            if is24 {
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
            if !always && !SkyTransitions.contains(active, timeOfDay: tm) { continue }
            let zone = SkyZones.zone(trueMin: tm, latDeg: lat, declRad: decl)
            guard config.shows(zone) else { continue }
            if switching && (isSunUp ? zone != .gold : zone == .gold) { continue }
            zones[slot] = zone
        }
        return SkyRing(zones: zones)
    }
}
