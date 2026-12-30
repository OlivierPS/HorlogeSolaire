//
//  SkyStripView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

/// La bande du ciel de 24 h. Deux échelles distinctes :
/// - l’horizontale suit la largeur offerte (jusqu’à `maxWidth`) : la bande peut s’étirer, par exemple
///   jusqu’à la largeur du cadran ;
/// - la verticale (hauteur, chiffres, épaisseur des traits) suit la largeur jusqu’à `scaleLimit`, puis
///   s’arrête : au-delà, la bande s’allonge sans grossir ni grandir.
/// Jusqu’à `scaleLimit`, le dessin est identique à celui d’une mise à l’échelle uniforme.
struct SkyStripView: View {
    let strip: SkyStrip
    /// Limites des heures latines (utiles seulement sur les cadrans latins).
    var showLatinMarks = false
    /// Largeur maximale de la bande.
    var maxWidth: CGFloat = 560
    /// Largeur au-delà de laquelle la hauteur, les chiffres et les traits ne grandissent plus
    /// (réduite quand la place verticale manque).
    var scaleLimit: CGFloat = 560

    private static let margin = 8.0
    private static let viewWidth = SkyStrip.width + 2 * margin
    private static let viewHeight = 48.0
    private static let barTop = 6.0
    private static let barBottom = 24.0
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    /// Les échelles d’un dessin : `sx` en points par unité de bande, `vs` pour tout le reste.
    private struct Metrics {
        let sx: Double
        let vs: Double
        let margin: Double

        init(width: Double, scaleLimit: Double) {
            vs = min(width, scaleLimit) / SkyStripView.viewWidth
            margin = SkyStripView.margin * vs
            sx = max(0, width - 2 * margin) / SkyStrip.width
        }

        /// Position horizontale d’une abscisse de la bande (0 à `SkyStrip.width`).
        func x(_ value: Double) -> Double { margin + value * sx }
        /// Une longueur verticale, ou une épaisseur de trait, de la conception d’origine.
        func y(_ value: Double) -> Double { value * vs }
        /// Taille des chiffres, en points : celle de la mise à l’échelle d’origine, sans grandir ensuite.
        var labelSize: Double { max(12 * vs, 11.5) }
    }

    /// La hauteur de la bande pour une largeur donnée.
    static func height(forWidth width: CGFloat, scaleLimit: CGFloat) -> CGFloat {
        viewHeight * min(width, scaleLimit) / viewWidth
    }

    var body: some View {
        StripLayout(maxWidth: maxWidth, scaleLimit: scaleLimit) {
            Canvas { context, size in
                let m = Metrics(width: size.width, scaleLimit: scaleLimit)
                Self.drawZones(&context, strip: strip, m: m, separators: differentiateWithoutColor)
                if showLatinMarks {
                    Self.drawMarks(&context, strip: strip, m: m)
                }
                Self.drawScale(&context, m: m)
                Self.drawCursor(&context, x: strip.cursor, m: m)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("24-hour sky strip")
    }

    /// La mise en page : toute la largeur offerte jusqu’à `maxWidth`, et la hauteur qui en découle.
    private struct StripLayout: Layout {
        let maxWidth: CGFloat
        let scaleLimit: CGFloat

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let width = min(proposal.width ?? maxWidth, maxWidth)
            return CGSize(width: width, height: SkyStripView.height(forWidth: width, scaleLimit: scaleLimit))
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
        }
    }

    private static func color(for zone: SkyZone) -> Color {
        zone == .day ? Palette.stripDay : Palette.zoneColor(zone)
    }

    private static func drawZones(_ context: inout GraphicsContext, strip: SkyStrip, m: Metrics, separators: Bool) {
        let sampleWidth = SkyStrip.width / Double(strip.zones.count)
        var start = 0
        var boundaries = Path()
        for s in 1...strip.zones.count {
            if s == strip.zones.count || strip.zones[s] != strip.zones[start] {
                let rect = CGRect(x: m.x(Double(start) * sampleWidth), y: m.y(barTop),
                                  width: Double(s - start) * sampleWidth * m.sx,
                                  height: m.y(barBottom - barTop))
                context.fill(Path(rect), with: .color(color(for: strip.zones[start])))
                if separators && s < strip.zones.count {
                    let x = m.x(Double(s) * sampleWidth)
                    boundaries.move(to: CGPoint(x: x, y: m.y(barTop)))
                    boundaries.addLine(to: CGPoint(x: x, y: m.y(barBottom)))
                }
                start = s
            }
        }
        // « Differentiate Without Color » : trait à chaque frontière de zone, avec liseré sombre.
        if separators {
            context.stroke(boundaries, with: .color(Palette.dialLow),
                           style: StrokeStyle(lineWidth: m.y(2.4), lineCap: .butt))
            context.stroke(boundaries, with: .color(Palette.ivory),
                           style: StrokeStyle(lineWidth: m.y(1), lineCap: .butt))
        }
    }

    private static func drawMarks(_ context: inout GraphicsContext, strip: SkyStrip, m: Metrics) {
        var dayPath = Path()
        for x in strip.dayMarks {
            dayPath.move(to: CGPoint(x: m.x(x), y: m.y(barTop)))
            dayPath.addLine(to: CGPoint(x: m.x(x), y: m.y(barBottom)))
        }
        context.stroke(dayPath, with: .color(Color.black.opacity(0.6)), lineWidth: m.y(0.8))
        var nightPath = Path()
        for x in strip.nightMarks {
            nightPath.move(to: CGPoint(x: m.x(x), y: m.y(barTop)))
            nightPath.addLine(to: CGPoint(x: m.x(x), y: m.y(barBottom)))
        }
        context.stroke(nightPath, with: .color(Color.white.opacity(0.5)), lineWidth: m.y(0.6))
    }

    /// Un trait par heure, un trait long et un chiffre toutes les 3 h, centrés sur le même x.
    private static func drawScale(_ context: inout GraphicsContext, m: Metrics) {
        var minor = Path()
        var major = Path()
        for h in 0...24 {
            let x = m.x(Double(h) * 15)
            if h % 3 == 0 {
                major.move(to: CGPoint(x: x, y: m.y(barBottom)))
                major.addLine(to: CGPoint(x: x, y: m.y(barBottom + 6)))
            } else {
                minor.move(to: CGPoint(x: x, y: m.y(barBottom)))
                minor.addLine(to: CGPoint(x: x, y: m.y(barBottom + 3)))
            }
        }
        context.stroke(minor, with: .color(Palette.textFaint), lineWidth: m.y(0.8))
        context.stroke(major, with: .color(Palette.textDim), lineWidth: m.y(1.2))
        for h in stride(from: 0, through: 24, by: 3) {
            context.draw(Text(pad(h)).font(.system(size: m.labelSize)).foregroundStyle(Palette.textDim),
                         at: CGPoint(x: m.x(Double(h) * 15), y: m.y(viewHeight - 0.5)), anchor: .bottom)
        }
    }

    /// Ligne or cernée de sombre, avec un repère triangulaire au-dessus de la bande.
    private static func drawCursor(_ context: inout GraphicsContext, x value: Double, m: Metrics) {
        let x = m.x(value)
        let casing = Palette.pageBackground.opacity(0.85)
        var line = Path()
        line.move(to: CGPoint(x: x, y: m.y(barTop)))
        line.addLine(to: CGPoint(x: x, y: m.y(barBottom + 6)))
        context.stroke(line, with: .color(casing),
                       style: StrokeStyle(lineWidth: m.y(4.4), lineCap: .round))
        context.stroke(line, with: .color(Palette.gold),
                       style: StrokeStyle(lineWidth: m.y(2), lineCap: .round))
        var marker = Path()
        marker.move(to: CGPoint(x: x - m.y(4.5), y: m.y(0.5)))
        marker.addLine(to: CGPoint(x: x + m.y(4.5), y: m.y(0.5)))
        marker.addLine(to: CGPoint(x: x, y: m.y(barTop + 0.5)))
        marker.closeSubpath()
        context.fill(marker, with: .color(Palette.gold))
        context.stroke(marker, with: .color(casing), lineWidth: m.y(1))
    }
}

#Preview("Sky strip, solar dial") {
    stripPreview(showLatinMarks: false)
}

#Preview("Sky strip, Latin marks") {
    stripPreview(showLatinMarks: true)
}

#Preview("Sky strip, stretched") {
    stripPreview(showLatinMarks: false, maxWidth: 900)
}

@MainActor
private func stripPreview(showLatinMarks: Bool, maxWidth: CGFloat = 560) -> some View {
    let input = PlaceRecord.greenwich.input(at: .now, timeType: .trueSolar)
    let state = ClockCalculator.state(for: input)
    return Group {
        if let strip = SkyStripCalculator.strip(for: state, input: input) {
            SkyStripView(strip: strip, showLatinMarks: showLatinMarks, maxWidth: maxWidth)
        }
    }
    .padding(24)
    .frame(width: 960)
    .background(Palette.pageBackground)
}
