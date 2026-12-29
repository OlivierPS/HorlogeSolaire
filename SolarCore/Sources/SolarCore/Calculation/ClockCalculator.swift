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
        let originDeg = handOriginDeg(for: input, effectiveStyle: style, tau: tau)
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
            zone = SkyZones.zone(trueMin: trueSec / 60, latDeg: lat, declRad: decl)
        }

        return ClockState(
            effectiveStyle: style, eotMinutes: eot, declRad: decl, h0: h0,
            utcSeconds: utc, meanSeconds: mean, trueSeconds: trueSec,
            shownSeconds: shown, quantizedSeconds: t, tau: tau, displayText: text,
            utcOffsetMin: offset, meanMinusCivilSec: meanMinusCivil,
            trueMinusCivilSec: trueMinusCivil,
            altitudeDeg: altitude, sunriseMin: sunrise, sunsetMin: sunset,
            dayLength: dayLength, latinHour: latinHour, currentZone: zone,
            cycleHours: input.cycleHours, originDeg: originDeg,
            hands: hands(style: style, tau: tau, t: t, cycle: input.cycleHours, originDeg: originDeg,
                         minuteHand: input.minuteHand && input.style == .solar),
            isDaytime: daytime, isLegalTime: isLegal)
    }

    /// Jour civil (minuit UTC) de l’heure affichée par le cadran : il change à minuit de l’échelle
    /// de temps affichée (légale, moyenne ou vraie ; les cadrans latins suivent l’heure vraie).
    private static func shownDay(for state: ClockState, input: ClockInput) -> Date {
        let whole = Int(floor(input.instant.timeIntervalSince1970))
        let delta = floorMod(state.shownSeconds - Double(state.utcSeconds) + 43_200, 86_400) - 43_200
        let shifted = Double(state.utcSeconds) + delta
        let days = (whole - state.utcSeconds) / 86_400 + Int(floor(shifted / 86_400))
        return Date(timeIntervalSince1970: Double(days) * 86_400)
    }

    private static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }

    /// Jour civil complet (minuit UTC) de l’heure affichée par le cadran : année, mois et jour, pour la ligne de date
    /// (`DateLine`). Même règle que `dayOfMonth` : le jour change à minuit de l’échelle de temps affichée.
    public static func shownDate(for state: ClockState, input: ClockInput) -> Date {
        shownDay(for: state, input: input)
    }

    /// Jour du mois de l’heure affichée par le cadran.
    public static func dayOfMonth(for state: ClockState, input: ClockInput) -> Int {
        utcCalendar.component(.day, from: shownDay(for: state, input: input))
    }

    /// Jour de la semaine de l’heure affichée : 1 = dimanche … 7 = samedi (calendrier grégorien).
    public static func weekday(for state: ClockState, input: ClockInput) -> Int {
        utcCalendar.component(.weekday, from: shownDay(for: state, input: input))
    }

    /// Angle de l’origine de l’échelle (0 = haut, sens horaire). Avec le zéro « switching » (latin de 12 h),
    /// l’heure 0 est en bas tant que le Soleil est levé (τ < 12), en haut tant qu’il est couché.
    /// Au repli polaire d’un cadran latin sur le solaire, le solaire de 24 h garde midi là où il était
    /// (origine du latin − 90°) ; celui de 12 h garde le 12 en haut.
    static func handOriginDeg(for input: ClockInput, effectiveStyle: DialStyle, tau: Double? = nil) -> Double {
        let zero = input.resolvedZeroPosition
        let requested: Double
        if zero == .switching, let tau {
            requested = tau < 12 ? ZeroPosition.bottom.degrees : ZeroPosition.top.degrees
        } else {
            requested = zero.degrees
        }
        guard effectiveStyle == .solar, input.style != .solar else { return requested }
        return input.cycleHours == .twentyFour ? floorMod(requested - 90, 360) : 0
    }

    private static func hands(style: DialStyle, tau: Double?, t: Double, cycle: CycleHours,
                              originDeg: Double, minuteHand: Bool) -> HandAngles {
        guard style != .solar, let tau else {
            if cycle == .twentyFour {
                let hour = floorMod(t / 240 + originDeg, 360)
                return minuteHand
                    ? HandAngles(hourDeg: hour, minuteDeg: t.truncatingRemainder(dividingBy: 3600) / 10)
                    : HandAngles(hourDeg: nil, minuteDeg: hour)
            }
            return HandAngles(hourDeg: floorMod(t.truncatingRemainder(dividingBy: 43_200) / 120 + originDeg, 360),
                              minuteDeg: t.truncatingRemainder(dividingBy: 3600) / 10)
        }
        let hours = Double(cycle.rawValue)
        let angle = floorMod(tau.truncatingRemainder(dividingBy: hours) * (360 / hours) + originDeg, 360)
        return HandAngles(hourDeg: nil, minuteDeg: angle)
    }
}
