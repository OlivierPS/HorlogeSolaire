public enum DayLength: Sendable, Equatable {
    case noSunrise
    case polarDay
    case regular(minutes: Double)
}

/// Angles en degrés, 0 = haut, sens horaire.
/// Pour `latinIndex`, `hourDeg` vaut nil et l'index unique est dans `minuteDeg`.
public struct HandAngles: Sendable, Equatable {
    public let hourDeg: Double?
    public let minuteDeg: Double
}

public struct ClockState: Sendable, Equatable {
    public let effectiveStyle: DialStyle
    public let eotMinutes: Double
    public let declRad: Double
    public let h0: Double
    public let utcSeconds: Int
    public let meanSeconds: Double
    public let trueSeconds: Double
    public let shownSeconds: Double
    public let quantizedSeconds: Double
    public let tau: Double?
    public let displayText: String
    public let utcOffsetMin: Double
    public let meanMinusCivilSec: Double
    public let trueMinusCivilSec: Double
    public let altitudeDeg: Double?
    public let sunriseMin: Double?
    public let sunsetMin: Double?
    public let dayLength: DayLength?
    public let latinHour: LatinHour?
    public let currentZone: SkyZone?
    /// Durée d'un tour de cadran.
    public let cycleHours: CycleHours
    /// Angle de l'origine de l'échelle (0 = haut, sens horaire), repli polaire compris.
    public let originDeg: Double
    public let hands: HandAngles
    /// Le Soleil est au-dessus de l'horizon (heure vraie). Nil sans latitude.
    public let isDaytime: Bool?
    /// Le cadran affiche l'heure légale du fuseau.
    public let isLegalTime: Bool
}
