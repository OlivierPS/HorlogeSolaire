//
//  ClockTimeText.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation

public enum ClockTimeText {
    /// L’heure d’un instant dans un fuseau, au format des réglages régionaux (24 h ou AM/PM, selon `locale`).
    /// Avec `withSeconds`, le style est « medium » (secondes comprises) ; sans, « short ».
    public static func text(_ instant: Date, timeZone: TimeZone,
                            withSeconds: Bool, locale: Locale = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateStyle = .none
        formatter.timeStyle = withSeconds ? .medium : .short
        return formatter.string(from: instant)
    }
}
