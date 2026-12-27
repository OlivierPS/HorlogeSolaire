//
//  SkyRingOpacity.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation

/// Opacité de l’anneau du ciel (0 à 1) : fonction pure, sans état.
public enum SkyRingOpacity {
    /// Opacité à une heure solaire vraie donnée (minutes, comme `SkyTransition`).
    /// Chaque zone de transition apparaît en fondu pendant `transitionDurationMinutes` avant son début,
    /// reste à 1 jusqu’à sa fin, puis disparaît en fondu pendant `transitionDurationMinutes`.
    /// Si deux fenêtres se chevauchent, la plus opaque l’emporte.
    public static func opacity(transitions: [SkyTransition], at minute: Double,
                               transitionDurationMinutes: Double) -> Double {
        var best = 0.0
        for transition in transitions {
            if transition.contains(minute) { return 1 }
            guard transitionDurationMinutes > 0,
                  minute >= transition.start - transitionDurationMinutes,
                  minute <= transition.end + transitionDurationMinutes else { continue }
            let progress = minute < transition.start
                ? (minute - (transition.start - transitionDurationMinutes)) / transitionDurationMinutes
                : ((transition.end + transitionDurationMinutes) - minute) / transitionDurationMinutes
            best = max(best, smooth(progress))
        }
        return best
    }

    /// Opacité de l’anneau d’un cadran à son instant. 0 : l’anneau n’est pas dessiné.
    public static func opacity(for state: ClockState, input: ClockInput,
                               config: SkyRingConfig, isExploring: Bool) -> Double {
        guard let lat = input.latitudeDeg else { return 0 }
        // En exploration, comme « Always », même avec « Never ».
        let visibility: RingVisibility = isExploring ? .always : config.visibility
        guard visibility != .never else { return 0 }
        let transitions = SkyTransitions.transitions(latDeg: lat, declRad: state.declRad, config: config)
        guard !transitions.isEmpty else { return 0 }
        if visibility == .always { return 1 }
        let nowMin = floorMod(state.trueSeconds, 86_400) / 60
        return opacity(transitions: transitions, at: nowMin, transitionDurationMinutes: config.transitionDuration.minutes)
    }

    /// Courbe douce de 0 à 1 (sans cassure aux extrémités).
    static func smooth(_ x: Double) -> Double {
        let c = min(max(x, 0), 1)
        return c * c * (3 - 2 * c)
    }
}

/// L’anneau et son opacité pour un instant. `opacity == 0` : rien à dessiner.
public struct SkyRingFrame: Sendable, Equatable {
    public let ring: SkyRing
    public let opacity: Double

    public var isVisible: Bool { opacity > 0 }

    public static let hidden = SkyRingFrame(ring: .empty, opacity: 0)
}

extension SkyRingCalculator {
    /// Calcule l’opacité d’abord ; l’anneau (360 échantillons) n’est calculé que s’il sera dessiné.
    public static func frame(for state: ClockState, input: ClockInput,
                             config: SkyRingConfig, isExploring: Bool) -> SkyRingFrame {
        let opacity = SkyRingOpacity.opacity(for: state, input: input, config: config,
                                             isExploring: isExploring)
        guard opacity > 0 else { return .hidden }
        let content = ring(for: state, input: input, config: config, isExploring: isExploring)
        return content.arcs.isEmpty ? .hidden : SkyRingFrame(ring: content, opacity: opacity)
    }
}

extension SkyRingFrame {
    /// L’anneau avec son opacité, prêt à être transmis au dessin.
    public var fadedRing: SkyRing { ring.withOpacity(opacity) }
}
