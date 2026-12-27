//
//  LegacySkySettings.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 26.12.2026.
//

/// Anciens réglages du ciel, lus tels quels dans les préférences (valeurs brutes, absentes si nil).
/// Pour un cadran : sa propre valeur, et la valeur globale d’avant en repli.
public struct LegacySkyValues: Sendable, Equatable {
    /// « off », « near » ou « always » (ancien `RingMode`).
    public var ringMode: String?
    public var showGoldenHour: Bool?
    /// « civil », « nautical » ou « astro » (ancien `NightSetting`).
    public var night: String?

    public init(ringMode: String? = nil, showGoldenHour: Bool? = nil, night: String? = nil) {
        self.ringMode = ringMode
        self.showGoldenHour = showGoldenHour
        self.night = night
    }
}

/// Réglages du ciel d’un cadran après migration.
public struct MigratedSkySettings: Sendable, Equatable {
    public let ring: SkyRingConfig
    public let nightStart: NightStart
}

/// Migration pure des réglages d’avant la version 2 vers les réglages par cadran.
/// L’ancien « Night begins at » (global) pilotait l’anneau, pas l’indicateur : il devient « Up to ».
/// L’indicateur jour/nuit garde son comportement d’origine (« Sunrise and sunset »).
public enum LegacySkySettings {
    public static func migrate(dial: LegacySkyValues, global: LegacySkyValues) -> MigratedSkySettings {
        let visibility = visibility(dial.ringMode) ?? visibility(global.ringMode) ?? .nearTwilight
        let golden = dial.showGoldenHour ?? global.showGoldenHour ?? true
        let limit = limit(dial.night) ?? limit(global.night) ?? .civil
        let ring = SkyRingConfig(visibility: visibility, transitionDuration: .thirtyMinutes,
                                 showsGoldenHour: golden, upTo: limit)
        return MigratedSkySettings(ring: ring, nightStart: .sunriseSunset)
    }

    private static func visibility(_ raw: String?) -> RingVisibility? {
        guard let raw else { return nil }
        switch raw {
        case "off": return .never
        case "near": return .nearTwilight
        case "always": return .always
        default: return nil
        }
    }

    private static func limit(_ raw: String?) -> TwilightLimit? {
        guard let raw else { return nil }
        switch raw {
        case "civil": return .civil
        case "nautical": return .nautical
        case "astro": return .astronomical
        default: return nil
        }
    }
}
