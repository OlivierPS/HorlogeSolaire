//
//  TimeExploration.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import Foundation

/// Date et heure légales fixées à la main (exploration dans le temps).
/// `wall` porte les champs année, mois, jour, heure et minute, lus en UTC : la même
/// heure légale vaut dans le fuseau de n'importe quel lieu.
struct TimeExploration: Equatable {
    var wall: Date

    private static var wallCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// Aujourd'hui à 12:00 heure légale, dans le fuseau donné.
    static func today(in timeZone: TimeZone, now: Date = .now) -> TimeExploration {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        var parts = local.dateComponents([.year, .month, .day], from: now)
        parts.hour = 12
        parts.minute = 0
        return TimeExploration(wall: wallCalendar.date(from: parts) ?? now)
    }

    /// L'instant réel correspondant à cette heure légale dans le fuseau donné.
    func instant(in timeZone: TimeZone) -> Date {
        let parts = Self.wallCalendar.dateComponents([.year, .month, .day, .hour, .minute], from: wall)
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        return local.date(from: parts) ?? wall
    }
    /// Date et heure légales (à la minute) d'un instant réel, lues dans le fuseau donné.
    static func at(_ instant: Date, in timeZone: TimeZone) -> TimeExploration {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        let parts = local.dateComponents([.year, .month, .day, .hour, .minute],
                                         from: instant.addingTimeInterval(30))
        return TimeExploration(wall: wallCalendar.date(from: parts) ?? instant)
    }

    /// Même heure légale, un autre jour.
    func settingDay(year: Int, month: Int, day: Int) -> TimeExploration {
        let calendar = Self.wallCalendar
        var parts = calendar.dateComponents([.hour, .minute], from: wall)
        parts.year = year
        parts.month = month
        parts.day = day
        return TimeExploration(wall: calendar.date(from: parts) ?? wall)
    }
    /// Même heure légale, avec le jour d’une date choisie dans un sélecteur (lue en UTC, comme `wall`).
    func settingDay(from picked: Date) -> TimeExploration {
        let day = Self.wallCalendar.dateComponents([.year, .month, .day], from: picked)
        return settingDay(year: day.year ?? 1970, month: day.month ?? 1, day: day.day ?? 1)
    }

    /// Même jour, avec l’heure et la minute d’une heure choisie dans un sélecteur (lue en UTC).
    func settingTime(from picked: Date) -> TimeExploration {
        let calendar = Self.wallCalendar
        let time = calendar.dateComponents([.hour, .minute], from: picked)
        var parts = calendar.dateComponents([.year, .month, .day], from: wall)
        parts.hour = time.hour
        parts.minute = time.minute
        return TimeExploration(wall: calendar.date(from: parts) ?? wall)
    }
}
