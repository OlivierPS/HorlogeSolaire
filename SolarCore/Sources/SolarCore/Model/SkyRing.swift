//
//  SkyRing.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


public enum RingMode: String, Sendable, CaseIterable {
    case near
    case always
    case off
}

public struct RingArc: Sendable, Equatable {
    public let startDeg: Double
    public let endDeg: Double
    public let zone: SkyZone
}

/// Anneau des crépuscules : une zone (ou rien pour le jour) par degré d'affichage, 0° en haut, sens horaire.
public struct SkyRing: Sendable, Equatable {
    public let zones: [SkyZone?]
    public let arcs: [RingArc]

    static let empty = SkyRing(zones: Array(repeating: nil, count: 360))

    init(zones: [SkyZone?]) {
        self.zones = zones
        var arcs: [RingArc] = []
        var run: SkyZone?
        var start = 0
        for k in 0...360 {
            let z: SkyZone? = k < 360 ? zones[k] : nil
            if z != run {
                if let current = run {
                    arcs.append(RingArc(startDeg: Double(start), endDeg: Double(k), zone: current))
                }
                run = z
                start = k
            }
        }
        self.arcs = arcs
    }

    /// Zone sous une graduation (nil pour les graduations d'heures et pour le jour).
    /// `hoursPerTurn` : 12 (cadran de 12 h) ou 24 ; `count` doit être un multiple de `hoursPerTurn`.
    public func tickZone(index: Int, count: Int, hoursPerTurn: Int = 12) -> SkyZone? {
        let perHour = count / hoursPerTurn
        if perHour == 0 || index % perHour == 0 { return nil }
        let k = Int((Double(index) * 360 / Double(count)).rounded()) % 360
        return zones[k]
    }
}
