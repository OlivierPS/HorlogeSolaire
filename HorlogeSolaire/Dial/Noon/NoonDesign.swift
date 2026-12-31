//
//  NoonDesign.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import SolarCore

/// Le design `noon00` (« Noon », « Midi ») : un disque noir sans aucun repère, un point à midi, une lunette étagée
/// (or le jour, bronze noirci la nuit) et des aiguilles effilées, en deux jeux de longueurs. 12 h seulement, tous les
/// types d’heure sauf Latin, ni trotteuse ni fenêtres de date. Sur le disque : l’anneau du ciel, en liseré fin qui
/// n’atteint pas le point, et le symbole jour/nuit en bas. La variante nuit a une lunette et un point de bronze noirci
/// et des aiguilles « phosphorescentes ».
///
/// Ce fichier ne contient que l’ordre et la manière de dessiner : la géométrie est dans `NoonMetrics`, les couleurs dans
/// `NoonLook`, l’outil de réglage dans `NoonTuner`.
nonisolated struct NoonDesign: DialDesign {
    /// `bezel` : Noon (lunette étagée). `glass` : Noon Glass, le même cadran sans lunette, le verre bord à bord, avec un liseré argent.
    enum Kind: Sendable { case bezel, glass }

    let kind: Kind

    var id: String { kind == .glass ? "noonglass00" : "noon00" }

    /// Noon Glass est un design à part entière, donc une famille à lui.
    var familyID: String { kind == .glass ? DialFamily.noonGlass : DialFamily.noon }

    var toneID: String { DialTone.dark }

    var title: LocalizedStringResource {
        switch kind {
        case .bezel: "Noon"
        case .glass: "Noon Glass"
        }
    }

    let capabilities = DialCapabilities(
        timeTypes: Set(TimeType.allCases).subtracting([.latin]),
        cycles: [.twelve],
        hasNightVariant: true,
        hasSecondHand: false,
        hasDateWindows: false)

    /// Normales (par défaut) et longues : même style, deux longueurs.
    let handSets = [DialHandSet(id: "regular", title: "Regular"),
                    DialHandSet(id: "long", title: "Long")]

    /// La géométrie : `standard` pour Noon, `glass` pour Noon Glass, sauf dans l’outil de réglage.
    var metrics: NoonMetrics

    init(kind: Kind = .bezel, metrics: NoonMetrics? = nil) {
        self.kind = kind
        self.metrics = metrics ?? (kind == .glass ? .glass : .standard)
    }

    /// Pas de trotteuse : cette couleur n’est jamais lue.
    func secondHandColor(variant: DialVariant) -> Color { .clear }

    func draw(into context: inout GraphicsContext, model: DialRenderModel) {
        let look = NoonLook.resolve(model.variant, nightHandBrightness: metrics.nightHandBrightness)
        let hands = resolvedHandsID(model.handsID) == "long" ? metrics.longHands : metrics.regularHands
        let ringDimming = model.variant == .night ? metrics.nightRingDimming : 1
        if let edge = metrics.glassEdge {
            drawFace(&context)
            drawGlassEdge(&context, edge: edge, dimming: model.variant == .night ? edge.nightDimming : 1)
        } else {
            drawBezel(&context, look: look)
            drawFace(&context)
        }
        drawRing(&context, ring: model.ring, separators: model.separators, dimming: ringDimming)
        drawDot(&context, look: look)
        if model.dayNight == .symbol, let isDay = model.isDaytime {
            drawSymbol(&context, isDay: isDay)
        }
        drawHands(&context, angles: model.state.hands, pair: hands, look: look)
    }

    private static func circle(_ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
    }

    // MARK: - Lunette, disque et point

    /// Des gradins de métal (dégradé conique, reflet en haut à gauche), séparés de filets sombres.
    private func drawBezel(_ context: inout GraphicsContext, look: NoonLook) {
        let metal = Gradient(stops: [
            .init(color: look.bezelDark, location: 0),
            .init(color: look.bezelLight, location: 0.14),
            .init(color: look.bezelMid, location: 0.32),
            .init(color: look.bezelDark, location: 0.52),
            .init(color: look.bezelMid, location: 0.72),
            .init(color: look.bezelLight, location: 0.90),
            .init(color: look.bezelDark, location: 1)
        ])
        for step in metrics.bezelSteps {
            context.stroke(Self.circle(step.radius),
                           with: .conicGradient(metal, center: .zero, angle: .degrees(step.angle)),
                           lineWidth: step.width)
        }
        for radius in metrics.bezelSeparators {
            context.stroke(Self.circle(radius), with: .color(look.bezelDark.opacity(0.9)), lineWidth: 0.7)
        }
        context.stroke(Self.circle(metrics.bezelOuterEdge), with: .color(look.bezelDark.opacity(0.8)), lineWidth: 0.8)
        context.stroke(Self.circle(metrics.bezelInnerEdge), with: .color(look.bezelDark), lineWidth: 1.4)
    }

    /// Le liseré du verre : un trait fin au bord du disque, vif d’un côté (lumière rasante) et presque éteint de l’autre, avec un
    /// faible retour de lumière à l’opposé. Le verre est plat : rien d’autre n’est dessiné.
    private func drawGlassEdge(_ context: inout GraphicsContext, edge: NoonMetrics.GlassEdge, dimming: Double) {
        let peak = edge.peakOpacity * dimming
        let back = edge.returnOpacity * dimming
        let silver = NoonLook.edgeSilver
        let gradient = Gradient(stops: [
            .init(color: silver.opacity(peak), location: 0),
            .init(color: silver.opacity(peak * 0.45), location: 0.10),
            .init(color: silver.opacity(peak * 0.08), location: 0.25),
            .init(color: silver.opacity(back * 0.4), location: 0.42),
            .init(color: silver.opacity(back), location: 0.5),
            .init(color: silver.opacity(back * 0.4), location: 0.58),
            .init(color: silver.opacity(peak * 0.08), location: 0.75),
            .init(color: silver.opacity(peak * 0.45), location: 0.90),
            .init(color: silver.opacity(peak), location: 1)
        ])
        context.stroke(Self.circle(edge.radius),
                       with: .conicGradient(gradient, center: .zero, angle: .degrees(edge.angle)),
                       lineWidth: edge.width)
    }

    private func drawFace(_ context: inout GraphicsContext) {
        let r = metrics.faceRadius
        let shading = GraphicsContext.Shading.radialGradient(
            Gradient(colors: [NoonLook.faceHigh, NoonLook.faceLow]),
            center: CGPoint(x: -0.27 * r, y: -0.37 * r), startRadius: 0, endRadius: 1.4 * r)
        context.fill(Self.circle(r), with: shading)
    }

    /// Le point de midi, de la couleur de la lunette.
    private func drawDot(_ context: inout GraphicsContext, look: NoonLook) {
        let r = metrics.dotRadius
        let dot = Self.circle(r).offsetBy(dx: 0, dy: metrics.dotCenterY)
        let shading = GraphicsContext.Shading.radialGradient(
            Gradient(colors: [look.bezelLight, look.bezelMid]),
            center: CGPoint(x: -0.25 * r, y: metrics.dotCenterY - 0.33 * r), startRadius: 0, endRadius: 1.25 * r)
        context.fill(dot, with: shading)
        context.stroke(dot, with: .color(look.bezelDark.opacity(0.9)), lineWidth: 0.6)
    }

    // MARK: - Anneau du ciel et symbole

    /// Liseré fin, avec l’opacité du fondu « Near twilight » (et `dimming` la nuit). La zone de jour n’est pas dessinée.
    private func drawRing(_ context: inout GraphicsContext, ring: SkyRing, separators: Bool, dimming: Double) {
        guard ring.opacity > 0, !ring.arcs.isEmpty else { return }
        var layer = context
        layer.opacity = ring.opacity * dimming
        let radius = metrics.ringRadius
        let style = StrokeStyle(lineWidth: metrics.ringWidth, lineCap: .butt, lineJoin: .round)
        for arc in ring.arcs where arc.zone != .day {
            let span = arc.endDeg - arc.startDeg
            var path = Path()
            if span >= 359.9 {
                path = Self.circle(radius)
            } else {
                let steps = max(1, Int(span.rounded(.up)))
                for s in 0...steps {
                    let a = (arc.startDeg + span * Double(s) / Double(steps)) * .pi / 180
                    let p = CGPoint(x: radius * sin(a), y: -radius * cos(a))
                    if s == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
            }
            layer.stroke(path, with: .color(Palette.zoneColor(arc.zone)), style: style)
        }
        guard separators else { return }
        // « Differentiate Without Color » : un trait à chaque frontière entre deux zones.
        let inner = radius - 7, outer = radius + 7
        var marks = Path()
        for a in ring.arcs {
            for b in ring.arcs where a.zone != b.zone {
                let gap = (b.startDeg - a.endDeg).truncatingRemainder(dividingBy: 360)
                guard abs(gap) < 0.01 || abs(abs(gap) - 360) < 0.01 else { continue }
                let angle = a.endDeg * .pi / 180
                marks.move(to: CGPoint(x: inner * sin(angle), y: -inner * cos(angle)))
                marks.addLine(to: CGPoint(x: outer * sin(angle), y: -outer * cos(angle)))
            }
        }
        layer.stroke(marks, with: .color(.black), style: StrokeStyle(lineWidth: 2.4, lineCap: .butt))
        layer.stroke(marks, with: .color(NoonLook.separatorLine), style: StrokeStyle(lineWidth: 1, lineCap: .butt))
    }

    /// Soleil ou lune, en bas du disque (là où un cadran porte souvent son nom).
    private func drawSymbol(_ context: inout GraphicsContext, isDay: Bool) {
        var c = context
        c.translateBy(x: 0, y: metrics.symbolY)
        if isDay {
            c.fill(Self.circle(5.5), with: .color(NoonLook.sun))
            var rays = Path()
            for k in 0..<8 {
                let a = Double(k) * .pi / 4
                rays.move(to: CGPoint(x: 8.5 * sin(a), y: -8.5 * cos(a)))
                rays.addLine(to: CGPoint(x: 12 * sin(a), y: -12 * cos(a)))
            }
            c.stroke(rays, with: .color(NoonLook.sun), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        } else {
            c.fill(ClassicDesign.moonPath(), with: .color(NoonLook.moon))
        }
    }

    // MARK: - Aiguilles

    private func drawHands(_ context: inout GraphicsContext, angles: HandAngles, pair: NoonMetrics.HandPair,
                           look: NoonLook) {
        context.drawLayer { layer in
            if let glow = look.glow {
                layer.addFilter(.shadow(color: glow.opacity(metrics.nightGlowOpacity),
                                        radius: metrics.nightGlowRadius, x: 0, y: 0))
            } else {
                layer.addFilter(.shadow(color: NoonLook.shadow.opacity(0.55), radius: 5, x: 2, y: 4))
            }
            if let hour = angles.hourDeg {
                drawHand(layer, degrees: hour, shape: pair.hour, look: look)
            }
            drawHand(layer, degrees: angles.minuteDeg, shape: pair.minute, look: look)
            layer.fill(Self.circle(metrics.pivotRadius), with: .color(look.hub))
            layer.fill(Self.circle(metrics.pinRadius), with: .color(.black.opacity(0.85)))
        }
    }

    /// Un cerf-volant effilé, à deux facettes (comme une dauphine) : le plus large à l’épaule, fin à la pointe.
    private func drawHand(_ layer: GraphicsContext, degrees: Double, shape: NoonMetrics.Hand, look: NoonLook) {
        var c = layer
        c.rotate(by: .degrees(degrees))
        let tip = CGPoint(x: 0, y: -shape.length)
        let left = CGPoint(x: -shape.shoulderHalfWidth, y: -shape.shoulderDistance)
        let right = CGPoint(x: shape.shoulderHalfWidth, y: -shape.shoulderDistance)
        let tail = CGPoint(x: 0, y: shape.tail)

        var leftFacet = Path()
        leftFacet.move(to: tip); leftFacet.addLine(to: left); leftFacet.addLine(to: tail)
        leftFacet.closeSubpath()
        var rightFacet = Path()
        rightFacet.move(to: tip); rightFacet.addLine(to: right); rightFacet.addLine(to: tail)
        rightFacet.closeSubpath()
        var edge = Path()
        edge.move(to: tip); edge.addLine(to: right); edge.addLine(to: tail); edge.addLine(to: left)
        edge.closeSubpath()

        c.fill(leftFacet, with: .color(look.handLight))
        c.fill(rightFacet, with: .color(look.handDark))
        c.stroke(edge, with: .color(look.handEdge), style: StrokeStyle(lineWidth: 0.5, lineJoin: .miter))
    }
}
