//
//  TimeExploration.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import Foundation

/// Date, et éventuellement heure, choisies à la main (exploration dans le temps).
/// `wall` porte les champs année, mois, jour, heure et minute, lus en UTC : la même
/// heure murale vaut dans le fuseau de n’importe quel lieu.
/// Tant que `timeFixed` est faux, seule la date compte : l’heure suit l’horloge du lieu de référence.
struct TimeExploration: Equatable {
    var wall: Date
    /// Vrai : l’heure a été choisie à la main, l’horloge est figée. Faux : elle continue de tourner.
    var timeFixed: Bool = true

    private static var wallCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// Aujourd’hui à 12:00 heure murale, dans le fuseau donné (heure fixée).
    static func today(in timeZone: TimeZone, now: Date = .now) -> TimeExploration {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        var parts = local.dateComponents([.year, .month, .day], from: now)
        parts.hour = 12
        parts.minute = 0
        return TimeExploration(wall: wallCalendar.date(from: parts) ?? now)
    }

    /// Aujourd’hui, à l’heure courante du fuseau donné, avec l’horloge qui continue de tourner.
    static func current(in timeZone: TimeZone, now: Date = .now) -> TimeExploration {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        let parts = local.dateComponents([.year, .month, .day, .hour, .minute], from: now)
        return TimeExploration(wall: wallCalendar.date(from: parts) ?? now, timeFixed: false)
    }

    /// L’instant réel correspondant à cette heure murale dans le fuseau donné (heure fixée).
    func instant(in timeZone: TimeZone) -> Date {
        let parts = Self.wallCalendar.dateComponents([.year, .month, .day, .hour, .minute], from: wall)
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        return local.date(from: parts) ?? wall
    }

    /// L’instant réel à afficher. Si l’heure n’est pas fixée, elle vient de l’horloge du fuseau de
    /// référence (secondes comprises) ; le tout est relu dans le fuseau du lieu actif.
    func instant(now: Date, reference: TimeZone, in target: TimeZone) -> Date {
        var parts = Self.wallCalendar.dateComponents([.year, .month, .day, .hour, .minute], from: wall)
        if timeFixed {
            parts.second = 0
        } else {
            var source = Calendar(identifier: .gregorian)
            source.timeZone = reference
            let current = source.dateComponents([.hour, .minute, .second], from: now)
            parts.hour = current.hour
            parts.minute = current.minute
            parts.second = current.second
        }
        var local = Calendar(identifier: .gregorian)
        local.timeZone = target
        return local.date(from: parts) ?? wall
    }

    /// Pour les sélecteurs : si l’heure n’est pas fixée, elle est remplacée par l’heure courante du fuseau de référence.
    func displayed(now: Date = .now, reference: TimeZone) -> TimeExploration {
        guard !timeFixed else { return self }
        let calendar = Self.wallCalendar
        var parts = calendar.dateComponents([.year, .month, .day], from: wall)
        var source = Calendar(identifier: .gregorian)
        source.timeZone = reference
        let current = source.dateComponents([.hour, .minute], from: now)
        parts.hour = current.hour
        parts.minute = current.minute
        return TimeExploration(wall: calendar.date(from: parts) ?? wall, timeFixed: false)
    }

    /// Date et heure légales (à la minute) d’un instant réel, lues dans le fuseau donné (heure fixée).
    static func at(_ instant: Date, in timeZone: TimeZone) -> TimeExploration {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        let parts = local.dateComponents([.year, .month, .day, .hour, .minute],
                                         from: instant.addingTimeInterval(30))
        return TimeExploration(wall: wallCalendar.date(from: parts) ?? instant)
    }

    /// Même heure murale, un autre jour. L’état de l’horloge (fixée ou non) ne change pas.
    func settingDay(year: Int, month: Int, day: Int) -> TimeExploration {
        let calendar = Self.wallCalendar
        var parts = calendar.dateComponents([.hour, .minute], from: wall)
        parts.year = year
        parts.month = month
        parts.day = day
        return TimeExploration(wall: calendar.date(from: parts) ?? wall, timeFixed: timeFixed)
    }

    /// Même heure murale, avec le jour d’une date choisie dans un sélecteur (lue en UTC, comme `wall`).
    func settingDay(from picked: Date) -> TimeExploration {
        let day = Self.wallCalendar.dateComponents([.year, .month, .day], from: picked)
        return settingDay(year: day.year ?? 1970, month: day.month ?? 1, day: day.day ?? 1)
    }

    /// Même jour, avec l’heure et la minute d’une heure choisie dans un sélecteur (lue en UTC).
    /// L’horloge est alors figée.
    func settingTime(from picked: Date) -> TimeExploration {
        let calendar = Self.wallCalendar
        let time = calendar.dateComponents([.hour, .minute], from: picked)
        var parts = calendar.dateComponents([.year, .month, .day], from: wall)
        parts.hour = time.hour
        parts.minute = time.minute
        return TimeExploration(wall: calendar.date(from: parts) ?? wall, timeFixed: true)
    }

    /// Vrai si le jour choisi est celui d’aujourd’hui dans le fuseau de référence.
    func isToday(now: Date = .now, reference: TimeZone) -> Bool {
        var source = Calendar(identifier: .gregorian)
        source.timeZone = reference
        let today = source.dateComponents([.year, .month, .day], from: now)
        let chosen = Self.wallCalendar.dateComponents([.year, .month, .day], from: wall)
        return today.year == chosen.year && today.month == chosen.month && today.day == chosen.day
    }

    /// Vrai si rien n’est à explorer : c’est aujourd’hui et l’horloge tourne.
    func isDefault(now: Date = .now, reference: TimeZone) -> Bool {
        !timeFixed && isToday(now: now, reference: reference)
    }

    /// Même heure (fixée ou non), mais le jour d’aujourd’hui dans le fuseau de référence.
    func settingToday(now: Date = .now, reference: TimeZone) -> TimeExploration {
        settingDay(from: Self.current(in: reference, now: now).wall)
    }

    /// Même jour, mais l’horloge repart : l’heure est de nouveau l’heure courante.
    var resumingClock: TimeExploration {
        TimeExploration(wall: wall, timeFixed: false)
    }

    /// Texte de l’écran : la date seule tant que l’heure n’est pas fixée, sinon la date et l’heure.
    var label: String {
        wall.formatted(Date.FormatStyle(date: .abbreviated,
                                        time: timeFixed ? .shortened : .omitted,
                                        timeZone: .gmt))
    }
}
