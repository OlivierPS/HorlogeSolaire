//
//  HandPainter.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

/// Dessine les aiguilles d’un jeu de Classic (`ClassicHandSet`) d’après sa forme.
nonisolated enum HandPainter {
    static func draw(into context: inout GraphicsContext, hands: HandAngles,
                     colors: HandColors, shape: ClassicHandShape) {
        context.drawLayer { layer in
            layer.addFilter(.shadow(color: Palette.shadow.opacity(0.55), radius: 5, x: 2, y: 4))
            switch shape {
            case let .dauphine(hour, minute):
                drawDauphine(layer, hands: hands, colors: colors, hour: hour, minute: minute)
            case let .breguet(hour, minute):
                drawBreguet(layer, hands: hands, colors: colors, hour: hour, minute: minute)
            }
        }
    }

    // MARK: Dauphine

    private static func drawDauphine(_ layer: GraphicsContext, hands: HandAngles, colors: HandColors,
                                     hour: DauphineHand, minute: DauphineHand) {
        if let hourDeg = hands.hourDeg {
            dauphineHand(layer, degrees: hourDeg, hand: hour,
                         light: colors.hourLight, dark: colors.hourDark, edgeColor: colors.edge)
        }
        dauphineHand(layer, degrees: hands.minuteDeg, hand: minute,
                     light: colors.minuteLight, dark: colors.minuteDark, edgeColor: colors.edge)
    }

    private static func dauphineHand(_ layer: GraphicsContext, degrees: Double, hand: DauphineHand,
                                     light: Color, dark: Color, edgeColor: Color) {
        var c = layer
        c.rotate(by: .degrees(degrees))
        let top = CGPoint(x: 0, y: -hand.tip)
        let bottom = CGPoint(x: 0, y: hand.tail)
        let left = CGPoint(x: -hand.shoulderHalfWidth, y: -hand.shoulderDistance)
        let right = CGPoint(x: hand.shoulderHalfWidth, y: -hand.shoulderDistance)

        var leftFacet = Path()
        leftFacet.move(to: top); leftFacet.addLine(to: left); leftFacet.addLine(to: bottom)
        leftFacet.closeSubpath()
        var rightFacet = Path()
        rightFacet.move(to: top); rightFacet.addLine(to: right); rightFacet.addLine(to: bottom)
        rightFacet.closeSubpath()
        var edge = Path()
        edge.move(to: top); edge.addLine(to: right); edge.addLine(to: bottom); edge.addLine(to: left)
        edge.closeSubpath()

        c.fill(leftFacet, with: .color(light))
        c.fill(rightFacet, with: .color(dark))
        c.stroke(edge, with: .color(edgeColor),
                 style: StrokeStyle(lineWidth: 0.6, lineJoin: .miter))
    }

    // MARK: Breguet

    private static func drawBreguet(_ layer: GraphicsContext, hands: HandAngles, colors: HandColors,
                                    hour: BreguetHand, minute: BreguetHand) {
        if let hourDeg = hands.hourDeg {
            breguetHand(layer, degrees: hourDeg, hand: hour, color: colors.pivot)
        }
        breguetHand(layer, degrees: hands.minuteDeg, hand: minute, color: colors.pivot)
    }

    private static func breguetHand(_ layer: GraphicsContext, degrees: Double,
                                    hand p: BreguetHand, color: Color) {
        var c = layer
        c.rotate(by: .degrees(degrees))
        let yBottom = p.ringY + p.ringR
        let yTop = p.ringY - p.ringR

        var stem = Path()
        stem.move(to: CGPoint(x: -p.base, y: p.tail))
        stem.addLine(to: CGPoint(x: -p.neck, y: yBottom))
        stem.addLine(to: CGPoint(x: p.neck, y: yBottom))
        stem.addLine(to: CGPoint(x: p.base, y: p.tail))
        stem.closeSubpath()

        let ring = Path(ellipseIn: CGRect(x: -p.ringR, y: yTop, width: 2 * p.ringR, height: 2 * p.ringR))

        var tip = Path()
        tip.move(to: CGPoint(x: -p.tipW, y: yTop))
        tip.addLine(to: CGPoint(x: 0, y: p.tipY))
        tip.addLine(to: CGPoint(x: p.tipW, y: yTop))
        tip.closeSubpath()

        c.fill(stem, with: .color(color))
        c.stroke(ring, with: .color(color), lineWidth: p.ringW)
        c.fill(tip, with: .color(color))
    }
}
