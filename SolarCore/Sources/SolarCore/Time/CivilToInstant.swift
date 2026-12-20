//
//  CivilToInstant.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func civilToInstant(year: Int, month: Int, day: Int, hour: Int, minute: Int,
                           timeZone: TimeZone) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
    let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: 0)
    guard let wallDate = calendar.date(from: parts) else {
        preconditionFailure("Invalid civil date \(year)-\(month)-\(day) \(hour):\(minute)")
    }
    let wall = wallDate.timeIntervalSince1970
    var t = wall - tzOffsetMin(wallDate, timeZone) * 60
    t = wall - tzOffsetMin(Date(timeIntervalSince1970: t), timeZone) * 60
    return Date(timeIntervalSince1970: t)
}
