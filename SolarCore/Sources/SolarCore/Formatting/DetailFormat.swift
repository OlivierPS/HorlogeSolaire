//
//  DetailFormat.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

/// Textes du panneau de détails.
public enum DetailFormat {
    private static let minus = "\u{2212}"

    private static func pad2(_ n: Int) -> String { String(format: "%02d", n) }

    /// HH:MM:SS (modulo 24 h).
    public static func clock(seconds: Int) -> String {
        let s = ((seconds % 86_400) + 86_400) % 86_400
        return "\(pad2(s / 3600)):\(pad2((s % 3600) / 60)):\(pad2(s % 60))"
    }

    /// HH:MM (modulo 24 h).
    public static func clock(minutes: Int) -> String {
        let m = ((minutes % 1440) + 1440) % 1440
        return "\(pad2(m / 60)):\(pad2(m % 60))"
    }

    /// Écart signé : « −32 min 15 s », « +5 min 08 s », « −1 h 32 min 15 s ».
    public static func offset(seconds: Int) -> String {
        if seconds == 0 { return "0 min 00 s" }
        let sign = seconds < 0 ? minus : "+"
        let a = abs(seconds)
        let h = a / 3600
        let m = (a % 3600) / 60
        let s = a % 60
        if h > 0 { return "\(sign)\(h) h \(pad2(m)) min \(pad2(s)) s" }
        return "\(sign)\(m) min \(pad2(s)) s"
    }

    /// Durée : « 8 h 36 min », « 43 min ».
    public static func duration(minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        return h > 0 ? "\(h) h \(pad2(m)) min" : "\(m) min"
    }

    /// Hauteur du Soleil : « −66.6° ».
    public static func altitude(degrees: Double) -> String {
        let rounded = (degrees * 10).rounded() / 10
        if rounded == 0 { return "0.0°" }
        return "\(rounded < 0 ? minus : "")\(String(format: "%.1f", abs(rounded)))°"
    }
}
