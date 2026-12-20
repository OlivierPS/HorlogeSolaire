//
//  SkyStripView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

struct SkyStripView: View {
    let strip: SkyStrip
    /// Limites des heures latines (utiles seulement sur les cadrans latins).
    var showLatinMarks = false
    /// Largeur maximale de la bande, réduite quand la place verticale manque.
    var maxWidth: CGFloat = 560

    private static let margin = 8.0
    private static let viewWidth = SkyStrip.width + 2 * margin
    private static let viewHeight = 48.0
    private static let barTop = 6.0
    private static let barBottom = 24.0
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        Canvas { context, size in
            let scale = size.width / Self.viewWidth
            let labelSize = max(12, 11.5 / scale)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: Self.margin, y: 0)
            Self.drawZones(&context, strip: strip, separators: differentiateWithoutColor)
            if showLatinMarks {
                Self.drawMarks(&context, strip: strip)
            }
            Self.drawScale(&context, labelSize: labelSize)
            Self.drawCursor(&context, x: strip.cursor)
        }
        .aspectRatio(Self.viewWidth / Self.viewHeight, contentMode: .fit)
        .frame(maxWidth: maxWidth)
        .accessibilityElement()
        .accessibilityLabel("24-hour sky strip")
    }

    private static func color(for zone: SkyZone) -> Color {
        zone == .day ? Palette.stripDay : Palette.zoneColor(zone)
    }

    private static func drawZones(_ context: inout GraphicsContext, strip: SkyStrip, separators: Bool) {
        let sampleWidth = SkyStrip.width / Double(strip.zones.count)
        var start = 0
        var boundaries = Path()
        for s in 1...strip.zones.count {
            if s == strip.zones.count || strip.zones[s] != strip.zones[start] {
                let rect = CGRect(x: Double(start) * sampleWidth, y: barTop,
                                  width: Double(s - start) * sampleWidth,
                                  height: barBottom - barTop)
                context.fill(Path(rect), with: .color(color(for: strip.zones[start])))
                if separators && s < strip.zones.count {
                    let x = Double(s) * sampleWidth
                    boundaries.move(to: CGPoint(x: x, y: barTop))
                    boundaries.addLine(to: CGPoint(x: x, y: barBottom))
                }
                start = s
            }
        }
        // « Differentiate Without Color » : trait à chaque frontière de zone, avec liseré sombre.
        if separators {
            context.stroke(boundaries, with: .color(Palette.dialLow),
                           style: StrokeStyle(lineWidth: 2.4, lineCap: .butt))
            context.stroke(boundaries, with: .color(Palette.ivory),
                           style: StrokeStyle(lineWidth: 1, lineCap: .butt))
        }
    }

    private static func drawMarks(_ context: inout GraphicsContext, strip: SkyStrip) {
        var dayPath = Path()
        for x in strip.dayMarks {
            dayPath.move(to: CGPoint(x: x, y: barTop))
            dayPath.addLine(to: CGPoint(x: x, y: barBottom))
        }
        context.stroke(dayPath, with: .color(Color.black.opacity(0.6)), lineWidth: 0.8)
        var nightPath = Path()
        for x in strip.nightMarks {
            nightPath.move(to: CGPoint(x: x, y: barTop))
            nightPath.addLine(to: CGPoint(x: x, y: barBottom))
        }
        context.stroke(nightPath, with: .color(Color.white.opacity(0.5)), lineWidth: 0.6)
    }

    /// Un trait par heure, un trait long et un chiffre toutes les 3 h, centrés sur le même x.
    private static func drawScale(_ context: inout GraphicsContext, labelSize: Double) {
        var minor = Path()
        var major = Path()
        for h in 0...24 {
            let x = Double(h) * 15
            if h % 3 == 0 {
                major.move(to: CGPoint(x: x, y: barBottom))
                major.addLine(to: CGPoint(x: x, y: barBottom + 6))
            } else {
                minor.move(to: CGPoint(x: x, y: barBottom))
                minor.addLine(to: CGPoint(x: x, y: barBottom + 3))
            }
        }
        context.stroke(minor, with: .color(Palette.textFaint), lineWidth: 0.8)
        context.stroke(major, with: .color(Palette.textDim), lineWidth: 1.2)
        for h in stride(from: 0, through: 24, by: 3) {
            context.draw(Text(pad(h)).font(.system(size: labelSize)).foregroundStyle(Palette.textDim),
                         at: CGPoint(x: Double(h) * 15, y: viewHeight - 0.5), anchor: .bottom)
        }
    }

    /// Ligne or cernée de sombre, avec un repère triangulaire au-dessus de la bande.
    private static func drawCursor(_ context: inout GraphicsContext, x: Double) {
        let casing = Palette.pageBackground.opacity(0.85)
        var line = Path()
        line.move(to: CGPoint(x: x, y: barTop))
        line.addLine(to: CGPoint(x: x, y: barBottom + 6))
        context.stroke(line, with: .color(casing),
                       style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
        context.stroke(line, with: .color(Palette.gold),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round))
        var marker = Path()
        marker.move(to: CGPoint(x: x - 4.5, y: 0.5))
        marker.addLine(to: CGPoint(x: x + 4.5, y: 0.5))
        marker.addLine(to: CGPoint(x: x, y: barTop + 0.5))
        marker.closeSubpath()
        context.fill(marker, with: .color(Palette.gold))
        context.stroke(marker, with: .color(casing), lineWidth: 1)
    }
}

#Preview("Sky strip, solar dial") {
    stripPreview(showLatinMarks: false)
}

#Preview("Sky strip, Latin marks") {
    stripPreview(showLatinMarks: true)
}

@MainActor
private func stripPreview(showLatinMarks: Bool) -> some View {
    let input = PlaceRecord.greenwich.input(at: .now, dial: .trueSolar, night: .nautical)
    let state = ClockCalculator.state(for: input)
    return Group {
        if let strip = SkyStripCalculator.strip(for: state, input: input) {
            SkyStripView(strip: strip, showLatinMarks: showLatinMarks)
        }
    }
    .padding(24)
    .frame(width: 600)
    .background(Palette.pageBackground)
}
