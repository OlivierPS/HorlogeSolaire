//
//  SextantDesign.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 01.01.2027.
//

import SwiftUI
import SolarCore

/// Les designs de la famille Sextant : `sextantsteel00` (lunette acier) et `sextantgold00` (lunette dorée). Un fond noir profond,
/// une lunette à deux cercles (le disque extérieur et un cercle intérieur), douze points et soixante repères (les minutes 1 et 4
/// de chaque intervalle de 5 minutes plus longs que les minutes 2 et 3), des aiguilles « seringue » : une tige fine, puis un index
/// en capsule qui porte l’insert lumineux. 12 h seulement, tous les types d’heure sauf Latin. La variante nuit a des points et
/// des inserts « phosphorescents ».
///
/// Faits : lunette, fond, graduations, aiguilles, moyeu, anneau du ciel (liseré), symbole jour/nuit et date à segments
/// (`SegmentGlyphs`) et trotteuse (`SecondHandShape`).
///
/// Ce fichier ne contient que l’ordre et la manière de dessiner : la géométrie est dans `SextantMetrics`, les couleurs dans
/// `SextantLook`.
nonisolated struct SextantDesign: DialDesign {
    /// `steel` : lunette acier. `gold` : disque extérieur doré, cercle intérieur acier.
    enum Bezel: Sendable { case steel, gold }

    /// Les angles des aiguilles après le pas du mouvement (`HandAngles` ne se construit que dans SolarCore).
    private struct SteppedAngles {
        let hourDeg: Double?
        let minuteDeg: Double
    }

    let bezel: Bezel
    var metrics: SextantMetrics

    var id: String { bezel == .gold ? "sextantgold00" : "sextantsteel00" }

    /// Chaque lunette est un design à part entière, donc une famille à elle (comme Noon et Noon Glass) : deux designs de
    /// même famille et de même teinte ne peuvent pas montrer le même type d'heure.
    var familyID: String { bezel == .gold ? DialFamily.sextantGold : DialFamily.sextantSteel }

    /// Le fond est noir dans les deux cas.
    var toneID: String { DialTone.dark }

    var title: LocalizedStringResource {
        switch bezel {
        case .steel: "Sextant Steel"
        case .gold: "Sextant Gold"
        }
    }

    /// `hasSecondHand` : la trotteuse est une vue à part (`SecondHandView`), dessinée d’après `secondHandShape`.
    /// `hasDateWindows` est l’interrupteur de la date : ici, des segments.
    let capabilities = DialCapabilities(
        timeTypes: Set(TimeType.allCases).subtracting([.latin]),
        cycles: [.twelve],
        hasNightVariant: true,
        hasSecondHand: true,
        hasDateWindows: true,
        hasNumericSeconds: true,
        weekdayFollowsDate: true)

    let handSets = [DialHandSet(id: "syringe", title: "Syringe")]

    init(bezel: Bezel = .steel, metrics: SextantMetrics = .standard) {
        self.bezel = bezel
        self.metrics = metrics
    }

    /// La trotteuse est une vue à part (`SecondHandView`) : sa couleur et sa forme viennent d’ici.
    func secondHandColor(variant: DialVariant) -> Color { SextantLook.resolve(variant).secondHand }

    func secondHandShape(variant: DialVariant) -> SecondHandShape {
        let m = metrics
        return SecondHandShape(tip: m.secondTip, tail: m.secondTail, width: m.secondWidth, roundCaps: false,
                               counterweightRadius: 0, counterweightY: 0,
                               capRadius: m.secondCapRadius, pinRadius: m.pinRadius, pinColor: SextantLook.pinColor,
                               shadowOpacity: 0.4, shadowRadius: 2.5, shadowOffset: CGSize(width: 1, height: 2))
    }

    func draw(into context: inout GraphicsContext, model: DialRenderModel) {
        let look = SextantLook.resolve(model.variant)
        drawBezel(&context, variant: model.variant)
        if bezel == .gold {
            let night = model.variant == .night
            context.fill(Self.circle(metrics.goldTrackOuterRadius),
                         with: .color(night ? SextantLook.goldNightTrack : SextantLook.goldDayTrack))
            context.fill(Self.circle(metrics.goldFaceRadius),
                         with: .color(night ? SextantLook.goldNightFace : SextantLook.goldDayFace))
        } else {
            context.fill(Self.circle(metrics.faceRadius), with: .color(look.face))
        }
        drawGraduations(&context, look: look, variant: model.variant)
        drawRing(&context, ring: model.ring, separators: model.separators,
                 dimming: model.variant == .night ? metrics.nightRingDimming : 1)
        // Sans date, avec les secondes en chiffres : l’heure en chiffres (le symbole reste à sa place, `symbolY`).
        let showsClock = model.numericSeconds && model.dayOfMonth == nil
        if model.dayNight == .symbol, let isDay = model.isDaytime {
            drawSymbol(&context, isDay: isDay, look: look)
        }
        if showsClock {
            drawClock(&context, look: look, time: Int(model.state.quantizedSeconds))
        } else {
            // Secondes en chiffres (heure légale) : elles prennent la place du jour de la semaine.
            let seconds = model.numericSeconds ? Int(model.state.quantizedSeconds) % 60 : nil
            drawDate(&context, look: look, weekday: model.weekday, dayOfMonth: model.dayOfMonth, seconds: seconds)
        }
        drawHands(&context, angles: steppedAngles(model.state.hands), look: look)
    }

    private static func circle(_ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
    }

    // MARK: - Lunette

    /// Le disque extérieur, son filet, puis le cercle intérieur. Les dégradés vont du haut à gauche vers le bas à droite
    /// (celui du cercle intérieur est inversé pour l’acier).
    private func drawBezel(_ context: inout GraphicsContext, variant: DialVariant) {
        let m = metrics
        if bezel == .gold {
            var metalLayer = context
            if variant == .night { metalLayer.opacity *= m.goldNightBezelOpacity }
            let r = m.goldOuterRadius
            metalLayer.fill(Self.circle(r), with: .linearGradient(
                SextantLook.satinGold, startPoint: CGPoint(x: -r, y: -r), endPoint: CGPoint(x: r, y: r)))
            return
        }
        let metal = SextantLook.bezelMetal(bezel)
        let r = m.outerRadius
        context.fill(Self.circle(r),
                     with: .linearGradient(metal.outer, startPoint: CGPoint(x: -r, y: -r), endPoint: CGPoint(x: r, y: r)))
        context.stroke(Self.circle(m.separatorRadius), with: .color(metal.separator), lineWidth: 0.8)
        let c = m.innerRingRadius
        let start = metal.innerReversed ? CGPoint(x: c, y: c) : CGPoint(x: -c, y: -c)
        let end = metal.innerReversed ? CGPoint(x: -c, y: -c) : CGPoint(x: c, y: c)
        context.stroke(Self.circle(c), with: .linearGradient(metal.inner, startPoint: start, endPoint: end),
                       lineWidth: m.innerRingWidth)
    }

    // MARK: - Graduations

    /// Douze points et quarante-huit repères. Gold : cœur peint en aplat et sertissage discret ; Steel conserve son relief.
    /// Les points restent sans halo, même la nuit.
    private func drawGraduations(_ context: inout GraphicsContext, look: SextantLook, variant: DialVariant) {
        let m = metrics
        let r = bezel == .gold ? m.goldDotRadius : m.dotRadius
        let dotCenter = bezel == .gold ? m.goldDotCenterRadius : m.dotCenterRadius
        let dotRim = bezel == .gold ? m.goldDotRimWidth : m.dotRimWidth
        let tickOuter = bezel == .gold ? m.goldTickOuterRadius : m.tickOuterRadius
        let shortOuter = bezel == .gold ? m.goldShortTickOuterRadius : m.shortTickOuterRadius
        let tickInner = bezel == .gold ? m.goldTickInnerRadius : m.tickInnerRadius
        let tickWidth = bezel == .gold ? m.goldTickWidth : m.tickWidth
        let shading = Gradient(stops: [
            .init(color: look.dotHigh, location: 0),
            .init(color: look.dot, location: 0.55),
            .init(color: look.dotEdge, location: 1)
        ])
        var ticks = Path()
        for i in 0..<60 {
            let a = Double(i) * .pi / 30
            let s = sin(a), c = -cos(a)
            if i % 5 == 0 {
                let center = CGPoint(x: dotCenter * s, y: dotCenter * c)
                let dot = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r))
                if bezel == .gold {
                    let metalOpacity = variant == .night ? m.goldDotNightMetalOpacity : 1
                    context.fill(dot, with: .color(look.handBody.opacity(metalOpacity)))
                    let insetRatio = min(max(m.goldDotPaintInsetRatio, 0), 1)
                    let paintRadius = r * (1 - insetRatio)
                    let paint = Path(ellipseIn: CGRect(x: center.x - paintRadius, y: center.y - paintRadius,
                                                      width: 2 * paintRadius, height: 2 * paintRadius))
                    context.fill(paint, with: .color(look.lume))
                    let relief = min(max(variant == .night ? m.goldDotNightRelief : m.goldDotDayRelief, 0), 1)
                    if relief > 0 && paintRadius > 0 {
                        let surface = Gradient(stops: [
                            .init(color: Color.white.opacity(relief * 0.6), location: 0),
                            .init(color: Color.clear, location: 0.45),
                            .init(color: Color.black.opacity(relief), location: 1)
                        ])
                        context.fill(paint, with: .radialGradient(
                            surface, center: CGPoint(x: center.x + m.goldDotLightX * paintRadius,
                                                     y: center.y + m.goldDotLightY * paintRadius),
                            startRadius: 0, endRadius: 1.5 * paintRadius))
                    }
                    if dotRim > 0 {
                        context.stroke(dot, with: .color(look.dotRim.opacity(metalOpacity)), lineWidth: dotRim)
                    }
                } else {
                    context.fill(dot, with: .radialGradient(
                        shading, center: CGPoint(x: center.x + m.dotHighlightX * r, y: center.y + m.dotHighlightY * r),
                        startRadius: 0, endRadius: 1.5 * r))
                    if dotRim > 0 {
                        context.stroke(dot, with: .color(look.dotRim), lineWidth: dotRim)
                    }
                }
            } else {
                let outer = (i % 5 == 1 || i % 5 == 4) ? tickOuter : shortOuter
                ticks.move(to: CGPoint(x: outer * s, y: outer * c))
                ticks.addLine(to: CGPoint(x: tickInner * s, y: tickInner * c))
            }
        }
        context.stroke(ticks, with: .color(look.tick), style: StrokeStyle(lineWidth: tickWidth, lineCap: .butt))
    }

    // MARK: - Anneau du ciel et symbole

    /// Liseré fin, avec l’opacité du fondu « Near twilight » (et `dimming` la nuit). La zone de jour n’est pas dessinée.
    /// Même dessin que Noon, à un autre rayon.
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
        let inner = radius - metrics.ringSeparatorHalfLength, outer = radius + metrics.ringSeparatorHalfLength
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
        layer.stroke(marks, with: .color(SextantLook.separatorOutline), style: StrokeStyle(lineWidth: 2.4, lineCap: .butt))
        layer.stroke(marks, with: .color(SextantLook.separatorLine), style: StrokeStyle(lineWidth: 1, lineCap: .butt))
    }

    /// Soleil ou lune, en bas du disque, entre les deux blocs de la date (à venir).
    private func drawSymbol(_ context: inout GraphicsContext, isDay: Bool, look: SextantLook) {
        var c = context
        c.translateBy(x: 0, y: metrics.symbolY)
        if isDay {
            c.fill(Self.circle(5.5), with: .color(look.segment))
            var rays = Path()
            for k in 0..<8 {
                let a = Double(k) * .pi / 4
                rays.move(to: CGPoint(x: 8.5 * sin(a), y: -8.5 * cos(a)))
                rays.addLine(to: CGPoint(x: 12 * sin(a), y: -12 * cos(a)))
            }
            c.stroke(rays, with: .color(look.segment), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        } else {
            c.fill(ClassicDesign.moonPath(), with: .color(look.segment))
        }
    }

    // MARK: - Date à segments

    /// Le jour de la semaine (deux lettres) et le quantième (deux chiffres), en segments, comme sur un LCD : chaque bloc est
    /// centré sur le rayon de sa minute (`weekdayMinute`, `dateMinute`), à `dateRadius` du pivot, et tourné pour que l’axe
    /// vertical de ses caractères soit ce rayon (le haut vers le centre).
    private func drawDate(_ context: inout GraphicsContext, look: SextantLook, weekday: Int?, dayOfMonth: Int?,
                          seconds: Int?) {
        if let seconds {
            drawBlock(&context, text: String(format: "%02d", seconds), minute: metrics.weekdayMinute, look: look)
        } else if let weekday {
            let letters = DialDateText.shortWeekday(weekday).prefix(2)
                .folding(options: .diacriticInsensitive, locale: nil).uppercased()
            drawBlock(&context, text: letters, minute: metrics.weekdayMinute, look: look)
        }
        if let dayOfMonth {
            drawBlock(&context, text: dateText(dayOfMonth), minute: metrics.dateMinute, look: look)
        }
    }

    /// Le texte du quantième sur deux cellules ; une cellule vide est un espace (segments éteints).
    private func dateText(_ day: Int) -> String {
        guard day < 10 else { return String(day) }
        switch metrics.dateDigits {
        case .leftAligned: return "\(day) "
        case .rightAligned: return " \(day)"
        case .zeroPadded: return "0\(day)"
        }
    }

    private func drawBlock(_ context: inout GraphicsContext, text: String, minute: Double, look: SextantLook,
                           separator: SextantMetrics.TimeSeparator? = nil) {
        let m = metrics
        let geometry = SegmentGeometry(height: m.dateSize, widthRatio: m.dateWidthRatio,
                                       thicknessRatio: m.dateThicknessRatio, gapRatio: m.dateGapRatio)
        let spacing = m.dateSpacingRatio * m.dateSize
        let count = Double(text.count)
        let total = count * geometry.width + (count - 1) * spacing
        let degrees = minute * 6
        let a = degrees * .pi / 180
        var c = context
        c.translateBy(x: m.dateRadius * sin(a), y: -m.dateRadius * cos(a))
        c.rotate(by: .degrees(degrees - 180))
        var x = -total / 2
        for character in text {
            var cell = c
            cell.translateBy(x: x, y: -geometry.height / 2)
            if SegmentGlyphs.supports(character) {
                let paths = SegmentGlyphs.paths(for: character, geometry: geometry, skew: m.dateSkew)
                if m.dateGhostOpacity > 0 {
                    cell.fill(paths.unlit, with: .color(look.segment.opacity(m.dateGhostOpacity)))
                }
                cell.fill(paths.lit, with: .color(look.segment))
            } else {
                // Caractère hors du jeu de segments (autre langue) : un texte épais, à la place.
                cell.draw(Text(String(character)).font(.system(size: geometry.height * 0.75, weight: .heavy))
                            .foregroundStyle(look.segment),
                          at: CGPoint(x: geometry.width / 2, y: geometry.height / 2), anchor: .center)
            }
            x += geometry.width + spacing
        }
        if let separator {
            // Le séparateur, à droite du groupe : un point en bas, ou deux points (un par demi-hauteur).
            let size = geometry.thickness
            let sx = total / 2 + 0.2 * geometry.height
            let rows: [Double] = separator == .colon
                ? [-0.25 * geometry.height, 0.25 * geometry.height]
                : [geometry.height / 2 - size / 2]
            var marks = Path()
            for cy in rows {
                marks.addRect(CGRect(x: sx - size / 2, y: cy - size / 2, width: size, height: size))
            }
            c.fill(marks, with: .color(look.segment))
        }
    }

    /// Le groupe des minutes de l’heure en chiffres est fixe : au repère de 6 h (30 minutes).
    static let clockMinutesMinute = 30.0

    /// Les textes de l’heure en chiffres : heures (sur deux cellules, sans zéro en tête), minutes et secondes, pour
    /// `time` secondes depuis minuit.
    static func clockTexts(time: Int, use24Hour: Bool) -> (hours: String, minutes: String, seconds: String) {
        let hour = (time / 3600) % 24
        let shown = use24Hour ? hour : (hour % 12 == 0 ? 12 : hour % 12)
        return (shown < 10 ? " \(shown)" : "\(shown)",
                String(format: "%02d", (time / 60) % 60),
                String(format: "%02d", time % 60))
    }

    /// Sans date, avec les secondes en chiffres : trois groupes de deux chiffres, les heures à la place du jour (7 h), les
    /// minutes au milieu (6 h), les secondes à la place du quantième (5 h).
    private func drawClock(_ context: inout GraphicsContext, look: SextantLook, time: Int) {
        let m = metrics
        let texts = Self.clockTexts(time: time, use24Hour: m.timeIs24Hour)
        drawBlock(&context, text: texts.hours, minute: m.weekdayMinute, look: look, separator: m.timeSeparator)
        drawBlock(&context, text: texts.minutes, minute: Self.clockMinutesMinute, look: look)
        drawBlock(&context, text: texts.seconds, minute: m.dateMinute, look: look)
    }

    // MARK: - Mouvement

    /// Un angle ramené au pas du mouvement : `perSecond` degrés par seconde de l’heure affichée (0,1° pour l’aiguille des
    /// minutes, 1/120° pour celle des heures), `step` secondes par pas. L’aiguille saute d’un pas entier : à 00 et à 30 secondes
    /// pour un pas de 30 s. Un pas de 1 seconde ou moins laisse l’angle tel quel (mouvement continu).
    static func snapped(_ degrees: Double, perSecond: Double, step: Double) -> Double {
        guard step > 1 else { return degrees }
        let size = step * perSecond
        return (degrees / size + 1e-9).rounded(.down) * size
    }

    private func steppedAngles(_ hands: HandAngles) -> SteppedAngles {
        let step = metrics.handStepSeconds
        return SteppedAngles(hourDeg: hands.hourDeg.map { Self.snapped($0, perSecond: 1.0 / 120, step: step) },
                             minuteDeg: Self.snapped(hands.minuteDeg, perSecond: 0.1, step: step))
    }

    // MARK: - Aiguilles

    /// Le jour : une seule couche (aiguilles, inserts, moyeu) avec l’ombre portée. La nuit : pas d’ombre, et seuls les deux
    /// inserts lumineux ont un halo (`lumeGlowSpread`, `lumeGlowOpacity`, `lumeGlowSteps`), dessiné après les aiguilles.
    private func drawHands(_ context: inout GraphicsContext, angles: SteppedAngles, look: SextantLook) {
        let m = metrics
        let isNight = look.glow != nil
        context.drawLayer { layer in
            if !isNight {
                layer.addFilter(.shadow(color: Palette.shadow.opacity(0.55), radius: 5, x: 2, y: 4))
            }
            if let hour = angles.hourDeg {
                drawHand(layer, degrees: hour, hand: m.hour, look: look, withLume: !isNight)
            }
            drawHand(layer, degrees: angles.minuteDeg, hand: m.minute, look: look, withLume: !isNight)
            let r = m.hubRadius
            layer.fill(Self.circle(r),
                       with: .linearGradient(look.hub, startPoint: CGPoint(x: -r, y: -r), endPoint: CGPoint(x: r, y: r)))
            layer.fill(Self.circle(m.pinRadius), with: .color(look.pin))
        }
        guard let glow = look.glow else { return }
        if let hour = angles.hourDeg {
            drawLume(context, degrees: hour, hand: m.hour, look: look, glow: glow)
        }
        drawLume(context, degrees: angles.minuteDeg, hand: m.minute, look: look, glow: glow)
    }

    /// Une « seringue à l’envers » : la tige fine près du moyeu, puis l’index en capsule, avec (ou sans) son insert lumineux.
    private func drawHand(_ layer: GraphicsContext, degrees: Double, hand: SextantMetrics.Hand, look: SextantLook,
                          withLume: Bool) {
        let m = metrics
        var c = layer
        c.rotate(by: .degrees(degrees))
        let w = m.indexWidth
        let stem = Path(CGRect(x: -m.stemWidth / 2, y: -hand.stemLength - 1, width: m.stemWidth, height: hand.stemLength + 1))
        let index = Path(roundedRect: CGRect(x: -w / 2, y: -hand.length, width: w, height: hand.indexLength), cornerRadius: w / 2)
        c.fill(stem, with: .color(look.handBody))
        c.fill(index, with: .color(look.handBody))
        c.stroke(index, with: .color(look.handEdge), lineWidth: 0.5)
        if withLume {
            c.fill(lumePath(for: hand), with: .color(look.lume))
        }
    }

    /// L’insert lumineux seul. La nuit (`glow` non nil), il est précédé de son halo : quelques capsules plus larges, de plus en
    /// plus étendues et transparentes (`lumeGlowSpread`, `lumeGlowOpacity`, `lumeGlowSteps`). Pas de filtre de flou : le rendu
    /// est net, réglable et léger.
    private func drawLume(_ layer: GraphicsContext, degrees: Double, hand: SextantMetrics.Hand, look: SextantLook,
                          glow: Color? = nil) {
        let m = metrics
        var c = layer
        c.rotate(by: .degrees(degrees))
        if let glow {
            let steps = max(m.lumeGlowSteps, 1)
            for k in stride(from: steps, through: 1, by: -1) {
                let spread = m.lumeGlowSpread * Double(k) / Double(steps)
                c.fill(lumePath(for: hand, expandedBy: spread),
                       with: .color(glow.opacity(m.lumeGlowOpacity / Double(steps))))
            }
        }
        c.fill(lumePath(for: hand), with: .color(look.lume))
    }

    private func lumePath(for hand: SextantMetrics.Hand, expandedBy spread: Double = 0) -> Path {
        let m = metrics
        let width = m.indexWidth - 2 * m.lumeSideInset
        return Path(roundedRect: CGRect(x: -width / 2 - spread, y: -hand.length + m.lumeEndInset - spread,
                                        width: width + 2 * spread,
                                        height: hand.indexLength - 2 * m.lumeEndInset + 2 * spread),
                    cornerRadius: width / 2 + spread)
    }
}
