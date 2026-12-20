//
//  CoordinateParser.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import Foundation

public enum CoordinateAxis: Sendable {
    case latitude
    case longitude
}

/// Lit une coordonnée saisie à la main : degrés décimaux, ou degrés-minutes-secondes,
/// avec ou sans lettre de point cardinal (N, S, E, W) avant ou après.
public enum CoordinateParser {
    public static func parse(_ text: String, axis: CoordinateAxis) -> Double? {
        var s = normalize(text)

        var hemisphere: Character?
        if let first = s.first, "NSEW".contains(first) {
            hemisphere = first
            s.removeFirst()
        } else if let last = s.last, "NSEW".contains(last) {
            hemisphere = last
            s.removeLast()
        }
        if let h = hemisphere {
            switch axis {
            case .latitude: guard h == "N" || h == "S" else { return nil }
            case .longitude: guard h == "E" || h == "W" else { return nil }
            }
        }

        guard let tokens = tokens(from: s.trimmingCharacters(in: .whitespaces)),
              (1...3).contains(tokens.count),
              let first = tokens.first, let degrees = Double(first) else { return nil }

        let negative = first.hasPrefix("-")
        var value = abs(degrees)
        if tokens.count >= 2 {
            guard value == value.rounded(), let minutes = unsigned(tokens[1]), minutes < 60 else { return nil }
            value += minutes / 60
            if tokens.count == 3 {
                guard let seconds = unsigned(tokens[2]), seconds < 60 else { return nil }
                value += seconds / 3600
            }
        }

        var result = value
        if negative {
            guard hemisphere == nil else { return nil }
            result = -value
        } else if hemisphere == "S" || hemisphere == "W" {
            result = -value
        }

        let limit = axis == .latitude ? 90.0 : 180.0
        guard abs(result) <= limit else { return nil }
        return result
    }

    private static func unsigned(_ token: String) -> Double? {
        guard !token.hasPrefix("-"), !token.hasPrefix("+"), let value = Double(token), value >= 0 else {
            return nil
        }
        return value
    }

    private static func normalize(_ text: String) -> String {
        var s = text.uppercased()
        for minus in ["\u{2212}", "\u{2013}", "\u{2014}"] { s = s.replacingOccurrences(of: minus, with: "-") }
        s = s.replacingOccurrences(of: "''", with: "\"")
        for prime in ["\u{2032}", "\u{2019}", "\u{00B4}", "`", "\u{2018}"] {
            s = s.replacingOccurrences(of: prime, with: "'")
        }
        for second in ["\u{2033}", "\u{201D}", "\u{201C}"] { s = s.replacingOccurrences(of: second, with: "\"") }
        for degree in ["\u{00BA}", "\u{02DA}"] { s = s.replacingOccurrences(of: degree, with: "\u{00B0}") }
        s = s.replacingOccurrences(of: ",", with: ".")
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Découpe en nombres ; renvoie nil dès qu'un caractère inattendu apparaît.
    private static func tokens(from s: String) -> [String]? {
        var tokens: [String] = []
        var current = ""
        for ch in s {
            if (ch.isASCII && ch.isNumber) || ch == "." || ch == "+" || ch == "-" {
                current.append(ch)
            } else if ch == "\u{00B0}" || ch == "'" || ch == "\"" || ch.isWhitespace {
                if !current.isEmpty {
                    tokens.append(current)
                    current = ""
                }
            } else {
                return nil
            }
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }
}
