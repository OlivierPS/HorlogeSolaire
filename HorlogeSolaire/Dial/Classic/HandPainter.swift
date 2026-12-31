//
//  HandPainter.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

nonisolated enum HandStyle: String, CaseIterable {
    case dauphine
    case breguet
}

/// Géométrie d'une aiguille Breguet (unités du cadran, 0 au pivot, pointe vers le haut).
private nonisolated struct BreguetHand {
    let tail: Double
    let base: Double
    let neck: Double
    let ringY: Double
    let ringR: Double
    let ringW: Double
    let tipW: Double
    let tipY: Double

    static let hour = BreguetHand(tail: 14, base: 3.2, neck: 2.2, ringY: -78, ringR: 8.5,
                                  ringW: 3, tipW: 2, tipY: -114)
    static let minute = BreguetHand(tail: 20, base: 2.6, neck: 1.6, ringY: -128, ringR: 6,
                                    ringW: 2.4, tipW: 1.5, tipY: -162)
}

nonisolated enum HandPainter {
    static func draw(into context: inout GraphicsContext, hands: HandAngles,
                     colors: HandColors, style: HandStyle) {
        context.drawLayer { layer in
            layer.addFilter(.shadow(color: Palette.shadow.opacity(0.55), radius: 5, x: 2, y: 4))
            switch style {
            case .dauphine: drawDauphine(layer, hands: hands, colors: colors)
            case .breguet: drawBreguet(layer, hands: hands, colors: colors)
            }
        }
    }

    // MARK: Dauphine

    private static func drawDauphine(_ layer: GraphicsContext, hands: HandAngles, colors: HandColors) {
        if let hour = hands.hourDeg {
            dauphineHand(layer, degrees: hour, tip: 108, shoulderX: 8, shoulderY: 34, tail: 16,
                         light: colors.hourLight, dark: colors.hourDark, edgeColor: colors.edge)
        }
        dauphineHand(layer, degrees: hands.minuteDeg, tip: 158, shoulderX: 5.5, shoulderY: 44, tail: 22,
                     light: colors.minuteLight, dark: colors.minuteDark, edgeColor: colors.edge)
    }

    private static func dauphineHand(_ layer: GraphicsContext, degrees: Double, tip: Double,
                                     shoulderX: Double, shoulderY: Double, tail: Double,
                                     light: Color, dark: Color, edgeColor: Color) {
        var c = layer
        c.rotate(by: .degrees(degrees))
        let top = CGPoint(x: 0, y: -tip)
        let bottom = CGPoint(x: 0, y: tail)
        let left = CGPoint(x: -shoulderX, y: -shoulderY)
        let right = CGPoint(x: shoulderX, y: -shoulderY)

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

    private static func drawBreguet(_ layer: GraphicsContext, hands: HandAngles, colors: HandColors) {
        if let hour = hands.hourDeg {
            breguetHand(layer, degrees: hour, hand: .hour, color: colors.pivot)
        }
        breguetHand(layer, degrees: hands.minuteDeg, hand: .minute, color: colors.pivot)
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
