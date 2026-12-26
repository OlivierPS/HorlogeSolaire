//
//  SkyRingConfig.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

/// Quand l’anneau du ciel est affiché (réglage « Show ring »).
public enum RingVisibility: String, Sendable, Codable, CaseIterable, Equatable {
    case never
    case nearTwilight
    case always
}

/// Durée du fondu d’apparition et de disparition (mode « Near twilight »), en minutes.
/// `off` : pas de fondu, l’anneau n’est visible que pendant la zone de transition elle-même.
public enum RingFade: Int, Sendable, Codable, CaseIterable, Equatable {
    case off = 0
    case tenMinutes = 10
    case twentyMinutes = 20
    case thirtyMinutes = 30
    case sixtyMinutes = 60

    public var minutes: Double { Double(rawValue) }
}

/// Configuration de l’anneau du ciel d’un cadran (et, plus tard, d’un slot ou d’un preset).
/// Type pur et copiable : aucune dépendance à l’interface ni aux préférences.
public struct SkyRingConfig: Sendable, Equatable, Codable {
    public var visibility: RingVisibility
    public var fade: RingFade
    public var showsGoldenHour: Bool
    public var upTo: TwilightLimit

    public init(visibility: RingVisibility = .nearTwilight, fade: RingFade = .thirtyMinutes,
                showsGoldenHour: Bool = true, upTo: TwilightLimit = .civil) {
        self.visibility = visibility
        self.fade = fade
        self.showsGoldenHour = showsGoldenHour
        self.upTo = upTo
    }

    /// Les valeurs d’avant la version 2 : « Near twilight », heure dorée, nuit civile.
    public static let standard = SkyRingConfig()

    /// Bande d’altitude du Soleil (°) que l’anneau peut montrer : de la limite `upTo`
    /// jusqu’à la fin de l’heure dorée (ou l’horizon sans heure dorée). Nil si rien n’est affiché.
    public var altitudeBand: (low: Double, high: Double)? {
        let high = showsGoldenHour ? SolarConstants.goldenMaxDeg : SolarConstants.horizonDeg
        if let depth = upTo.depthDeg { return (depth, high) }
        return showsGoldenHour ? (SolarConstants.horizonDeg, high) : nil
    }

    /// Vrai si l’anneau peut dessiner cette zone. Le jour et la nuit ne sont jamais dessinés.
    public func shows(_ zone: SkyZone) -> Bool {
        switch zone {
        case .gold: showsGoldenHour
        case .civil, .naut, .astro: upTo.includes(zone)
        case .day, .night: false
        }
    }
}
