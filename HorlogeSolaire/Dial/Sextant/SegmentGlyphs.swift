//
//  SegmentGlyphs.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 01.01.2027.
//

import SwiftUI

/// Les caractères d’un affichage à segments (14 segments : les 7 d’un chiffre, plus deux verticales centrales et quatre
/// diagonales, pour former des lettres comme M, V ou W). Fonctions pures : un caractère et une géométrie donnent deux tracés,
/// les segments allumés et les segments éteints (qu’un LCD laisse entrevoir).
///
/// Caractères connus : les chiffres, l’espace, et les lettres des jours de la semaine en français et en anglais (A, D, E, F, H,
/// I, J, L, M, O, R, S, T, U, V, W). Pour tout autre caractère, `supports` dit non : le design se rabat sur un texte.
///
///     a
///    ───
/// f │h i j│ b
///    g1 g2
/// e │k l m│ c
///    ───
///     d
nonisolated enum SegmentGlyphs {
    enum Segment: CaseIterable, Sendable { case a, b, c, d, e, f, g1, g2, h, i, j, k, l, m }

    /// « g » est le segment central gauche (g1), « G » le central droit (g2).
    private static func pattern(_ letters: String) -> Set<Segment> {
        var set = Set<Segment>()
        for character in letters {
            switch character {
            case "a": set.insert(.a)
            case "b": set.insert(.b)
            case "c": set.insert(.c)
            case "d": set.insert(.d)
            case "e": set.insert(.e)
            case "f": set.insert(.f)
            case "g": set.insert(.g1)
            case "G": set.insert(.g2)
            case "h": set.insert(.h)
            case "i": set.insert(.i)
            case "j": set.insert(.j)
            case "k": set.insert(.k)
            case "l": set.insert(.l)
            case "m": set.insert(.m)
            default: break
            }
        }
        return set
    }

    private static let patterns: [Character: Set<Segment>] = [
        "0": pattern("abcdef"), "1": pattern("bc"), "2": pattern("abgGed"), "3": pattern("abcdG"), "4": pattern("fgGbc"),
        "5": pattern("afgGcd"), "6": pattern("afgGecd"), "7": pattern("abc"), "8": pattern("abcdefgG"), "9": pattern("abcdfgG"),
        " ": [],
        "A": pattern("abcefgG"), "D": pattern("abcdil"), "E": pattern("adefgG"), "F": pattern("aefgG"),
        "H": pattern("bcefgG"), "I": pattern("adil"), "J": pattern("bcde"), "L": pattern("def"), "M": pattern("bcefhj"),
        "O": pattern("abcdef"), "R": pattern("abefgGm"), "S": pattern("afgGcd"), "T": pattern("ail"), "U": pattern("bcdef"),
        "V": pattern("efkj"), "W": pattern("bcefkm")
    ]

    static func supports(_ character: Character) -> Bool {
        patterns[character] != nil
    }

    /// Les segments allumés et éteints d’un caractère, dans une cellule dont le coin haut gauche est l’origine. `skew` incline
    /// les segments (décalage horizontal par unité de hauteur, vers la droite en haut) ; 0 : droit.
    static func paths(for character: Character, geometry: SegmentGeometry, skew: Double = 0) -> (lit: Path, unlit: Path) {
        let on = patterns[character] ?? []
        var lit = Path()
        var unlit = Path()
        for segment in Segment.allCases {
            let points = geometry.polygon(segment).map {
                CGPoint(x: $0.x + skew * (geometry.height - $0.y), y: $0.y)
            }
            var polygon = Path()
            polygon.move(to: points[0])
            for point in points.dropFirst() { polygon.addLine(to: point) }
            polygon.closeSubpath()
            if on.contains(segment) { lit.addPath(polygon) } else { unlit.addPath(polygon) }
        }
        return (lit, unlit)
    }
}

/// Les dimensions d’une cellule de caractère, en unités du cadran : tout se déduit de la hauteur et de trois rapports.
nonisolated struct SegmentGeometry: Equatable, Sendable {
    let height: Double
    let width: Double
    /// Épaisseur des segments et espace entre deux segments.
    let thickness: Double
    let gap: Double

    init(height: Double, widthRatio: Double, thicknessRatio: Double, gapRatio: Double) {
        self.height = height
        self.width = height * widthRatio
        self.thickness = height * thicknessRatio
        self.gap = height * gapRatio
    }

    /// Le contour d’un segment : un hexagone allongé (horizontal ou vertical), ou un parallélogramme (diagonale).
    func polygon(_ segment: SegmentGlyphs.Segment) -> [CGPoint] {
        let t = thickness, gp = gap
        let half = t / 2, cx = width / 2, cy = height / 2
        let inset = t * 0.11
        let upperEnd = cy - t * 0.45 - gp, lowerStart = cy + t * 0.45 + gp
        switch segment {
        case .a: return Self.horizontal(half + gp, width - half - gp, half, t)
        case .d: return Self.horizontal(half + gp, width - half - gp, height - half, t)
        case .g1: return Self.horizontal(half + gp, cx - gp / 2, cy, t * 0.9)
        case .g2: return Self.horizontal(cx + gp / 2, width - half - gp, cy, t * 0.9)
        case .f: return Self.vertical(half, half + gp, upperEnd, t)
        case .b: return Self.vertical(width - half, half + gp, upperEnd, t)
        case .e: return Self.vertical(half, lowerStart, height - half - gp, t)
        case .c: return Self.vertical(width - half, lowerStart, height - half - gp, t)
        case .i: return Self.vertical(cx, t + gp, upperEnd, t * 0.9)
        case .l: return Self.vertical(cx, lowerStart, height - t - gp, t * 0.9)
        case .h:
            return Self.diagonal(CGPoint(x: t + gp + inset, y: t + gp + inset),
                                 CGPoint(x: cx - t * 0.5 - gp, y: cy - t * 0.5 - gp), t * 0.8)
        case .j:
            return Self.diagonal(CGPoint(x: width - t - gp - inset, y: t + gp + inset),
                                 CGPoint(x: cx + t * 0.5 + gp, y: cy - t * 0.5 - gp), t * 0.8)
        case .k:
            return Self.diagonal(CGPoint(x: t + gp + inset, y: height - t - gp - inset),
                                 CGPoint(x: cx - t * 0.5 - gp, y: cy + t * 0.5 + gp), t * 0.8)
        case .m:
            return Self.diagonal(CGPoint(x: width - t - gp - inset, y: height - t - gp - inset),
                                 CGPoint(x: cx + t * 0.5 + gp, y: cy + t * 0.5 + gp), t * 0.8)
        }
    }

    private static func horizontal(_ x0: Double, _ x1: Double, _ yc: Double, _ t: Double) -> [CGPoint] {
        let h = t / 2
        return [CGPoint(x: x0, y: yc), CGPoint(x: x0 + h, y: yc - h), CGPoint(x: x1 - h, y: yc - h),
                CGPoint(x: x1, y: yc), CGPoint(x: x1 - h, y: yc + h), CGPoint(x: x0 + h, y: yc + h)]
    }

    private static func vertical(_ xc: Double, _ y0: Double, _ y1: Double, _ t: Double) -> [CGPoint] {
        let h = t / 2
        return [CGPoint(x: xc, y: y0), CGPoint(x: xc + h, y: y0 + h), CGPoint(x: xc + h, y: y1 - h),
                CGPoint(x: xc, y: y1), CGPoint(x: xc - h, y: y1 - h), CGPoint(x: xc - h, y: y0 + h)]
    }

    private static func diagonal(_ p: CGPoint, _ q: CGPoint, _ t: Double) -> [CGPoint] {
        let dx = q.x - p.x, dy = q.y - p.y
        let length = (dx * dx + dy * dy).squareRoot()
        let nx = -dy / length * t / 2, ny = dx / length * t / 2
        return [CGPoint(x: p.x + nx, y: p.y + ny), CGPoint(x: q.x + nx, y: q.y + ny),
                CGPoint(x: q.x - nx, y: q.y - ny), CGPoint(x: p.x - nx, y: p.y - ny)]
    }
}
