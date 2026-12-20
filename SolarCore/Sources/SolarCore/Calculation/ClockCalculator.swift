import Foundation

public enum ClockCalculator {
    public static func state(for input: ClockInput) -> ClockState {
        let sun = SunEphemeris.position(at: input.instant)
        let eot = sun.eotMinutes
        let decl = sun.declRad

        let wholeSeconds = Int(floor(input.instant.timeIntervalSince1970))
        let utc = ((wholeSeconds % 86_400) + 86_400) % 86_400
        let mean = floorMod(Double(utc) + 240 * input.longitudeDeg, 86_400)
        let trueSec = floorMod(mean + 60 * eot, 86_400)
        let offset = tzOffsetMin(input.instant, input.timeZone)
        let civil = floorMod(Double(utc) + 60 * offset, 86_400)

        let lat = input.latitudeDeg
        let h0 = lat.map {
            SolarGeometry.hourAngleDeg(altDeg: SolarConstants.horizonDeg, latDeg: $0, declRad: decl)
        } ?? 0
        let hasSunEvents = h0 > 0 && h0 < 180

        let style: DialStyle = (input.style != .solar && hasSunEvents) ? input.style : .solar
        let isLatin = style != .solar
        let isMeanShown = !isLatin && input.solarMode == .meanTime
        let isLegal = !isLatin && input.usesLegalTime
        let shown = isLegal ? civil : (isMeanShown ? mean : trueSec)
        let t = floor(shown)

        let tau = isLatin ? LatinHours.tau(trueMin: t / 60, h0: h0) : nil
        let text: String
        if let tau {
            text = fmtTau12(tau)
        } else {
            let h = Int(floor(t / 3600))
            let m = Int(floor(t.truncatingRemainder(dividingBy: 3600) / 60))
            text = String(format: "%02d:%02d", h, m)
        }

        let meanMinusCivil = 240 * input.longitudeDeg - offset * 60
        let trueMinusCivil = meanMinusCivil + 60 * eot
        /// Heure vraie moins heure affichée, en minutes.
        let shift = isLegal ? trueMinusCivil / 60 : (isMeanShown ? eot : 0)

        var altitude: Double?
        var sunrise: Double?
        var sunset: Double?
        var dayLength: DayLength?
        var latinHour: LatinHour?
        var zone: SkyZone?
        var daytime: Bool?
        if let lat {
            let alt = SolarGeometry.altitudeDeg(trueMin: trueSec / 60, latDeg: lat, declRad: decl)
            altitude = alt
            daytime = alt >= SolarConstants.horizonDeg
            if hasSunEvents {
                sunrise = 720 - 4 * h0 - shift
                sunset = 720 + 4 * h0 - shift
            }
            dayLength = h0 <= 0 ? .noSunrise : (h0 >= 180 ? .polarDay : .regular(minutes: 8 * h0))
            latinHour = LatinHours.hour(trueMin: trueSec / 60, h0: h0)
            zone = SkyZones.zone(trueMin: trueSec / 60, latDeg: lat, declRad: decl, night: input.night)
        }

        return ClockState(
            effectiveStyle: style, eotMinutes: eot, declRad: decl, h0: h0,
            utcSeconds: utc, meanSeconds: mean, trueSeconds: trueSec,
            shownSeconds: shown, quantizedSeconds: t, tau: tau, displayText: text,
            utcOffsetMin: offset, meanMinusCivilSec: meanMinusCivil,
            trueMinusCivilSec: trueMinusCivil,
            altitudeDeg: altitude, sunriseMin: sunrise, sunsetMin: sunset,
            dayLength: dayLength, latinHour: latinHour, currentZone: zone,
            latinNoon: input.latinNoon,
            hands: hands(style: style, tau: tau, t: t, noon: input.latinNoon),
            isDaytime: daytime, isLegalTime: isLegal)
    }

    /// Jour du mois de l’heure affichée par le cadran : il change à minuit de l’échelle
    /// de temps affichée (légale, moyenne ou vraie ; les cadrans latins suivent l’heure vraie).
    public static func dayOfMonth(for state: ClockState, input: ClockInput) -> Int {
        let whole = Int(floor(input.instant.timeIntervalSince1970))
        let delta = floorMod(state.shownSeconds - Double(state.utcSeconds) + 43_200, 86_400) - 43_200
        let shifted = Double(state.utcSeconds) + delta
        let days = (whole - state.utcSeconds) / 86_400 + Int(floor(shifted / 86_400))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar.component(.day, from: Date(timeIntervalSince1970: Double(days) * 86_400))
    }

    private static func hands(style: DialStyle, tau: Double?, t: Double, noon: LatinNoon) -> HandAngles {
        let rot = noon == .top ? 180.0 : 0.0
        guard style != .solar, let tau else {
            return HandAngles(hourDeg: t.truncatingRemainder(dividingBy: 43_200) / 120,
                              minuteDeg: t.truncatingRemainder(dividingBy: 3600) / 10)
        }
        let hourAngle = (tau.truncatingRemainder(dividingBy: 12) * 30 + rot)
            .truncatingRemainder(dividingBy: 360)
        if style == .latinIndex {
            return HandAngles(hourDeg: nil, minuteDeg: hourAngle)
        }
        return HandAngles(hourDeg: hourAngle,
                          minuteDeg: tau.truncatingRemainder(dividingBy: 1) * 360)
    }
}
