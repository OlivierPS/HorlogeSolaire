//
//  SkyTransitions.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

import Foundation

/// Zone de transition : période où le Soleil est dans la bande d’altitude de l’anneau
/// (heure dorée et crépuscules choisis). Minutes solaires vraies depuis minuit vrai du jour
/// de l’instant (720 = midi vrai) ; peut déborder de [0, 1440] sur les jours voisins.
public struct SkyTransition: Sendable, Equatable {
    public let start: Double
    public let end: Double

    public func contains(_ minute: Double, margin: Double = 0) -> Bool {
        minute >= start - margin && minute <= end + margin
    }
}

public enum SkyTransitions {
    /// Zones de transition de la veille, du jour et du lendemain, triées et fusionnées quand
    /// elles se touchent (nuit blanche, Soleil de minuit, nuit polaire). La déclinaison du
    /// jour est utilisée pour les trois jours (écart de quelques secondes).
    /// Vide si le Soleil n’entre jamais dans la bande (ou si la bande est vide).
    public static func transitions(latDeg: Double, declRad: Double,
                                   config: SkyRingConfig) -> [SkyTransition] {
        guard let band = config.altitudeBand else { return [] }
        let hLow = SolarGeometry.hourAngleDeg(altDeg: band.low, latDeg: latDeg, declRad: declRad)
        let hHigh = SolarGeometry.hourAngleDeg(altDeg: band.high, latDeg: latDeg, declRad: declRad)
        // 0 : altitude jamais atteinte ; 180 : toujours dépassée.
        guard hLow.isFinite, hHigh.isFinite, hLow > 0, hHigh < 180 else { return [] }

        var raw: [SkyTransition] = []
        for day in -1...1 {
            let origin = 1440 * Double(day)
            raw.append(SkyTransition(start: origin + 720 - 4 * hLow, end: origin + 720 - 4 * hHigh))
            raw.append(SkyTransition(start: origin + 720 + 4 * hHigh, end: origin + 720 + 4 * hLow))
        }
        raw = raw.filter { $0.end - $0.start > 1e-9 }.sorted { $0.start < $1.start }

        var merged: [SkyTransition] = []
        for transition in raw {
            if let last = merged.last, transition.start <= last.end + 1e-6 {
                merged[merged.count - 1] = SkyTransition(start: last.start, end: max(last.end, transition.end))
            } else {
                merged.append(transition)
            }
        }
        return merged
    }

    /// Vrai si l’heure du jour (minutes solaires vraies, modulo 24 h) tombe dans une zone de transition.
    public static func contains(_ transitions: [SkyTransition], timeOfDay minute: Double) -> Bool {
        var u = minute.truncatingRemainder(dividingBy: 1440)
        if u < 0 { u += 1440 }
        for j in -1...1 {
            let t = u + 1440 * Double(j)
            if transitions.contains(where: { $0.contains(t) }) { return true }
        }
        return false
    }
}
