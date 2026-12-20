//
//  IsValidTz.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


import Foundation

public func isValidTz(_ identifier: String) -> Bool {
    TimeZone(identifier: identifier) != nil
}
