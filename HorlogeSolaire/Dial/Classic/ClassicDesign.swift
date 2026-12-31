//
//  ClassicDesign.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

import SwiftUI
import SolarCore

/// Les designs de la famille Classic : `classic00` (clair, avec variante nuit) et `classic01` (foncé) pour les heures normales,
/// `classiclatin00` et `classiclatin01` pour les heures latines (même dessin, autres capacités) : lunette dorée, fond « blanc
/// horlogerie » ou sombre, graduations, chiffres, fenêtres de date, symbole jour/nuit et aiguilles. Il dessine ce que contient
/// un `DialRenderModel`, dans l’ordre décrit par `Architecture/drawing.md`.
///
/// Ce fichier ne contient que l’ordre et la manière de dessiner : tous les nombres sont dans `ClassicMetrics`.
nonisolated struct ClassicDesign: DialDesign {
    enum Style: Sendable { case light, dark }

    /// Le système d’heures du design : normales (solaire vrai, solaire moyen, légal) ou latines.
    enum HourSystem: Sendable { case normal, latin }

    let style: Style
    var hourSystem: HourSystem = .normal
    /// Les nombres du dessin. `standard`, sauf pour une variante ou dans un outil de réglage.
    var metrics = ClassicMetrics.standard

    /// Les jeux d’aiguilles, dans l’ordre du menu ; le premier est celui par défaut. `ClassicHandSet.standard`, sauf pour une variante.
    var hands = ClassicHandSet.standard
    /// Les couleurs du jour (et du foncé), et de la nuit du clair. `nil` : celles du style (`ClassicLook.light` et `.dark`).
    var look: ClassicLook? = nil
    var nightLook: ClassicLook? = nil

    var handSets: [DialHandSet] { hands.map { DialHandSet(id: $0.id, title: $0.title) } }

    var id: String {
        switch (hourSystem, style) {
        case (.normal, .light): "classic00"
        case (.normal, .dark): "classic01"
        case (.latin, .light): "classiclatin00"
        case (.latin, .dark): "classiclatin01"
        }
    }

    var familyID: String { DialFamily.classic }

    var toneID: String { style == .light ? DialTone.light : DialTone.dark }

    var title: LocalizedStringResource {
        switch (hourSystem, style) {
        case (.normal, .light): "Classic"
        case (.normal, .dark): "Classic Dark"
        case (.latin, .light): "Classic Latin"
        case (.latin, .dark): "Classic Latin Dark"
        }
    }

    /// Le clair a une variante nuit (le thème sombre) ; le foncé n’en a pas. Les heures normales : tous les types sauf le
    /// latin, trotteuse et fenêtres de date. Les heures latines : le latin, sans trotteuse ni fenêtres de date (pas encore
    /// dessinées). Les deux tours de cadran dans les deux cas.
    var capabilities: DialCapabilities {
        switch hourSystem {
        case .normal:
            DialCapabilities(timeTypes: Set(TimeType.allCases).subtracting([.latin]), hasNightVariant: style == .light)
        case .latin:
            DialCapabilities(timeTypes: [.latin], hasNightVariant: style == .light,
                             hasSecondHand: false, hasDateWindows: false)
        }
    }

    /// Clair : le thème clair le jour, et le sombre la nuit (sa variante nuit). Foncé : toujours le sombre.
    func theme(variant: DialVariant) -> ClassicLook {
        switch (style, variant) {
        case (.light, .day): look ?? .light
        case (.light, _): nightLook ?? .dark
        default: look ?? .dark
        }
    }

    func secondHandColor(variant: DialVariant) -> Color { theme(variant: variant).secondHand }

    func draw(into context: inout GraphicsContext, model: DialRenderModel) {
        Self.paint(into: &context, model: model, handsID: resolvedHandsID(model.handsID),
                   theme: theme(variant: model.variant), metrics: metrics, hands: hands)
    }

    static let roman = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]

    static func paint(into context: inout GraphicsContext, model: DialRenderModel, handsID: String,
                      theme: ClassicLook, metrics m: ClassicMetrics = .standard,
                      hands: [ClassicHandSet] = ClassicHandSet.standard) {
        let state = model.state, ring = model.ring, dayNight = model.dayNight
        let isDaytime = model.isDaytime
        let dayOfMonth = model.dayOfMonth, weekday = model.weekday
        // Le jeu d’aiguilles : `handsID` est déjà résolu par `draw` ; un identifiant inconnu donne le premier jeu.
        let handShape = (hands.first { $0.id == handsID } ?? hands.first ?? ClassicHandSet.standard[0]).shape
        drawBezelAndFace(&context, theme: theme, m: m)
        // Filets qui encadrent l’anneau et les graduations : retirés sur les cadrans de 24 h
        // (voir `ClassicMetrics.showsRulesOn24Hour`).
        if state.cycleHours == .twelve || m.showsRulesOn24Hour {
            context.stroke(circle(m.ruleOuterRadius), with: .color(theme.rule), lineWidth: m.ruleWidth)
            context.stroke(circle(m.ruleInnerRadius), with: .color(theme.rule), lineWidth: m.ruleWidth)
        }
        drawFadingRing(&context, ring: ring, theme: theme, separators: model.separators, m: m)
        drawTicks(&context, state: state, ring: ring, theme: theme, m: m)
        if state.effectiveStyle != .solar {
            drawNumerals(&context, state: state, theme: theme, m: m)
        } else if state.cycleHours == .twentyFour {
            let emphasis = state.hands.hourDeg != nil ? m.twoHandsNumerals : m.oneHandNumerals
            drawHourNumerals(&context, state: state, hidingThreeOClock: dayOfMonth != nil,
                             emphasis: emphasis, theme: theme, m: m)
        }
        if let weekday {
            drawWeekdayWindow(&context, weekday: weekday, theme: theme, m: m)
        }
        if let dayOfMonth {
            drawDateWindow(&context, day: dayOfMonth, theme: theme, m: m)
        }
        if dayNight == .symbol, let isDay = isDaytime {
            drawSymbol(&context, isDay: isDay, theme: theme, m: m)
        }
        let colors = state.isLegalTime ? theme.legalHands : theme.hands
        HandPainter.draw(into: &context, hands: state.hands, colors: colors, shape: handShape)
        drawPivot(&context, color: colors.pivot, pin: theme.pin, m: m)
    }

    private static func circle(_ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
    }

    private static func drawBezelAndFace(_ context: inout GraphicsContext, theme: ClassicLook, m: ClassicMetrics) {
        context.fill(circle(m.bezelRadius), with: .color(theme.bezel))
        context.stroke(circle(m.rimRadius), with: .color(theme.rim), lineWidth: m.rimWidth)
        drawFace(&context, theme: theme, m: m)
    }

    /// Dégradé radial SVG à point focal : cercle de fin en (0, -0.15) de la boîte, rayon 1 ;
    /// foyer en (0.5, 0.4). Boîte englobante = disque du fond (de côté 2 × `faceRadius`).
    private static func drawFace(_ context: inout GraphicsContext, theme: ClassicLook, m: ClassicMetrics) {
        let hi = theme.faceHigh
        let lo = theme.faceLow
        let r = m.faceRadius
        let box = 2 * r
        let focus = CGPoint(x: 0, y: -r + 0.4 * box)
        let edge = CGPoint(x: -r, y: -r - 0.15 * box)
        let steps = 96
        context.drawLayer { layer in
            layer.clip(to: circle(r))
            layer.fill(circle(r), with: .color(Color(srgb: lo)))
            for i in 0..<steps {
                let t = 1 - Double(i) / Double(steps)
                let center = CGPoint(x: focus.x + t * (edge.x - focus.x),
                                     y: focus.y + t * (edge.y - focus.y))
                let radius = t * box
                let color = SRGBColor.mix(hi, lo, t)
                let path = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                  width: 2 * radius, height: 2 * radius))
                layer.fill(path, with: .color(Color(srgb: color)))
            }
        }
    }

    private static func drawRing(_ context: inout GraphicsContext, ring: SkyRing, theme: ClassicLook, m: ClassicMetrics) {
        let radius = m.ringRadius
        let style = StrokeStyle(lineWidth: m.ringWidth, lineCap: .butt, lineJoin: .round)
        for arc in ring.arcs {
            let span = arc.endDeg - arc.startDeg
            var path = Path()
            if span >= 359.9 {
                path = circle(radius)
            } else {
                let steps = max(1, Int(span.rounded(.up)))
                for s in 0...steps {
                    let a = (arc.startDeg + span * Double(s) / Double(steps)) * .pi / 180
                    let p = CGPoint(x: radius * sin(a), y: -radius * cos(a))
                    if s == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
            }
            if let underlay = theme.ringUnderlay, arc.zone != .day {
                context.stroke(path, with: .color(underlay), style: style)
            }
            context.stroke(path, with: .color(Palette.zoneColor(arc.zone)), style: style)
        }
    }

    /// « Differentiate Without Color » : un trait à chaque frontière entre deux zones de l’anneau, sur toute sa largeur.
    /// Un liseré sombre sous un trait ivoire reste visible sur toutes les couleurs.
    private static func drawRingSeparators(_ context: inout GraphicsContext, ring: SkyRing, theme: ClassicLook,
                                           m: ClassicMetrics) {
        let inner = m.ringRadius - m.ringWidth / 2
        let outer = m.ringRadius + m.ringWidth / 2
        var path = Path()
        for a in ring.arcs {
            for b in ring.arcs where a.zone != b.zone {
                let gap = (b.startDeg - a.endDeg).truncatingRemainder(dividingBy: 360)
                guard abs(gap) < 0.01 || abs(abs(gap) - 360) < 0.01 else { continue }
                let angle = a.endDeg * .pi / 180
                path.move(to: CGPoint(x: inner * sin(angle), y: -inner * cos(angle)))
                path.addLine(to: CGPoint(x: outer * sin(angle), y: -outer * cos(angle)))
            }
        }
        context.stroke(path, with: .color(theme.ringSeparatorOutline),
                       style: StrokeStyle(lineWidth: 2.4, lineCap: .butt))
        context.stroke(path, with: .color(theme.ringSeparatorLine),
                       style: StrokeStyle(lineWidth: 1, lineCap: .butt))
    }

    /// Anneau et séparateurs, avec l’opacité du fondu « Near twilight ». À 0, rien n’est dessiné ;
    /// à 1, le dessin est celui d’avant. C’est ici que se règle l’effet du fondu selon le cadran.
    private static func drawFadingRing(_ context: inout GraphicsContext, ring: SkyRing,
                                       theme: ClassicLook, separators: Bool, m: ClassicMetrics) {
        guard ring.opacity > 0, !ring.arcs.isEmpty else { return }
        if ring.opacity >= 1 {
            drawRing(&context, ring: ring, theme: theme, m: m)
            if separators { drawRingSeparators(&context, ring: ring, theme: theme, m: m) }
        } else {
            var faded = context
            faded.opacity = ring.opacity
            drawRing(&faded, ring: ring, theme: theme, m: m)
            if separators { drawRingSeparators(&faded, ring: ring, theme: theme, m: m) }
        }
    }

    /// Graduations par heure et durée d’un tour en heures.
    /// 12 h : 5 par heure (solaire), 10 (latin). 24 h : 6 par heure (solaire, heures vraies), 4 (latin).
    /// 24 h à deux aiguilles : piste des minutes (60 graduations, un repère toutes les 5 minutes) ;
    /// la petite aiguille se lit sur les chiffres.
    private static func tickScale(for state: ClockState) -> (perHour: Int, hours: Int) {
        let isLatin = state.effectiveStyle != .solar
        switch state.cycleHours {
        case .twelve: return (isLatin ? 10 : 5, 12)
        case .twentyFour:
            if state.hands.hourDeg != nil { return (5, 12) }
            return (isLatin ? 4 : 6, 24)
        }
    }

    /// La teinte d’un repère de minute ou de demi-heure : neutre, ou celle de la zone du ciel qui le porte.
    private nonisolated enum Shade { case plain, day, light, dark }

    private nonisolated struct ShadedPaths {
        var plain = Path(), day = Path(), light = Path(), dark = Path()

        var isEmpty: Bool { plain.isEmpty && day.isEmpty && light.isEmpty && dark.isEmpty }

        mutating func add(_ segment: Path, _ shade: Shade) {
            switch shade {
            case .plain: plain.addPath(segment)
            case .day: day.addPath(segment)
            case .light: light.addPath(segment)
            case .dark: dark.addPath(segment)
            }
        }
    }

    private static func drawTicks(_ context: inout GraphicsContext, state: ClockState,
                                  ring: SkyRing, theme: ClassicLook, m: ClassicMetrics) {
        let (perHour, hours) = tickScale(for: state)
        let count = perHour * hours
        let isMinuteTrack = state.cycleHours == .twentyFour && state.hands.hourDeg != nil
        let hourIndex = isMinuteTrack ? m.fiveMinute : (state.cycleHours == .twentyFour ? m.hour24 : m.hour12)
        let outer = m.tickOuterRadius
        var hourPath = Path()
        var halfPaths = ShadedPaths(), minutePaths = ShadedPaths()
        for i in 0..<count {
            let isHour = i % perHour == 0
            let isHalf = perHour % 2 == 0 && i % perHour == perHour / 2
            let index = isHour ? hourIndex : (isHalf ? m.half : m.minute)
            let angle = Double(i) * 2 * .pi / Double(count)
            var segment = Path()
            segment.move(to: CGPoint(x: outer * sin(angle), y: -outer * cos(angle)))
            segment.addLine(to: CGPoint(x: index.innerRadius * sin(angle), y: -index.innerRadius * cos(angle)))
            if isHour {
                hourPath.addPath(segment)
                continue
            }
            let shade: Shade
            if let zone = ring.tickZone(index: i, count: count, hoursPerTurn: hours) {
                shade = zone == .day ? .day : (Palette.isLightZone(zone) ? .light : .dark)
            } else {
                shade = .plain
            }
            if isHalf {
                halfPaths.add(segment, shade)
            } else {
                minutePaths.add(segment, shade)
            }
        }
        strokeShaded(&context, minutePaths, width: m.minute.width, ring: ring, theme: theme)
        strokeShaded(&context, halfPaths, width: m.half.width, ring: ring, theme: theme)
        context.stroke(hourPath, with: .color(theme.tickHour),
                       style: StrokeStyle(lineWidth: hourIndex.width, lineCap: .butt))
    }

    private static func strokeShaded(_ context: inout GraphicsContext, _ paths: ShadedPaths, width: Double,
                                     ring: SkyRing, theme: ClassicLook) {
        guard !paths.isEmpty else { return }
        let thin = StrokeStyle(lineWidth: width, lineCap: .butt)
        if ring.opacity >= 1 {
            context.stroke(paths.plain, with: .color(theme.tickMinute), style: thin)
            context.stroke(paths.day, with: .color(theme.tickOnDay), style: thin)
            context.stroke(paths.light, with: .color(theme.tickOnLightZone), style: thin)
            context.stroke(paths.dark, with: .color(theme.tickOnDarkZone), style: thin)
        } else {
            // Anneau en fondu : les repères suivent. Base neutre, puis couleur de zone avec l’opacité.
            var base = paths.plain
            base.addPath(paths.day)
            base.addPath(paths.light)
            base.addPath(paths.dark)
            context.stroke(base, with: .color(theme.tickMinute), style: thin)
            var faded = context
            faded.opacity = ring.opacity
            faded.stroke(paths.day, with: .color(theme.tickOnDay), style: thin)
            faded.stroke(paths.light, with: .color(theme.tickOnLightZone), style: thin)
            faded.stroke(paths.dark, with: .color(theme.tickOnDarkZone), style: thin)
        }
    }

    /// 12 h : l’heure n occupe [n-1, n] de τ ; son centre est à (n - 0,5) × 30° de l’origine de l’échelle.
    /// 24 h : deux séries I–XII (jour, puis nuit), centrées à (n - 0,5) × 15° ;
    /// la série de nuit est plus petite et plus discrète.
    private static func drawNumerals(_ context: inout GraphicsContext, state: ClockState,
                                     theme: ClassicLook, m: ClassicMetrics) {
        let offset = state.originDeg * .pi / 180
        let count = state.cycleHours.rawValue
        let is24 = state.cycleHours == .twentyFour
        let radius = is24 ? m.numeralRadius24 : m.numeralRadius12
        for i in 0..<count {
            let a = (Double(i) + 0.5) * 2 * .pi / Double(count) + offset
            let point = CGPoint(x: radius * sin(a), y: -radius * cos(a))
            let isNight = i >= 12
            let size = is24 ? (isNight ? m.numeralSizeNight24 : m.numeralSizeDay24) : m.numeralSize12
            let color = isNight ? theme.tickMinute : theme.tickHour
            context.draw(Text(roman[i % 12]).font(.system(size: size, design: .serif)).foregroundStyle(color),
                         at: point, anchor: .center)
        }
    }

    /// Cadrans solaires de 24 h : heures 1 à 24 (minuit s’écrit 24), sur le repère de l’heure, à partir de
    /// l’origine de l’échelle. Les chiffres que dit `emphasis` sont un peu plus grands. La fenêtre du
    /// quantième, à 3 h, remplace le chiffre qui s’y trouve (6 ou 18), comme sur bien des montres.
    private static func drawHourNumerals(_ context: inout GraphicsContext, state: ClockState,
                                         hidingThreeOClock: Bool, emphasis: NumeralEmphasis,
                                         theme: ClassicLook, m: ClassicMetrics) {
        for hour in 0..<24 {
            let degrees = (Double(hour) * 15 + state.originDeg).truncatingRemainder(dividingBy: 360)
            if hidingThreeOClock && abs(degrees - 90) < 0.5 { continue }
            let a = degrees * .pi / 180
            let point = CGPoint(x: m.hourNumeralRadius * sin(a), y: -m.hourNumeralRadius * cos(a))
            let isMajor = emphasis.isMajor(hour: hour)
            let size = isMajor ? m.hourNumeralMajorSize : (emphasis == .none ? m.hourNumeralFlatSize : m.hourNumeralMinorSize)
            let font = Font.system(size: size, weight: isMajor ? .medium : .regular, design: .serif)
            context.draw(Text(String(hour == 0 ? 24 : hour)).font(font).monospacedDigit()
                            .foregroundStyle(theme.tickHour),
                         at: point, anchor: .center)
        }
    }

    /// Quantième classique à 3 h, dessiné avant les aiguilles.
    private static func drawDateWindow(_ context: inout GraphicsContext, day: Int, theme: ClassicLook, m: ClassicMetrics) {
        let label = Text(String(day))
            .font(.system(size: m.dateFontSize, weight: .medium, design: .serif))
            .monospacedDigit()
            .foregroundStyle(theme.tickHour)
        drawWindow(&context, rect: m.dateWindow, label: label, theme: theme, m: m)
    }

    /// Jour de la semaine, à gauche du quantième : même fenêtre.
    private static func drawWeekdayWindow(_ context: inout GraphicsContext, weekday: Int, theme: ClassicLook,
                                          m: ClassicMetrics) {
        let label = Text(DialDateText.shortWeekday(weekday).uppercased())
            .font(.system(size: m.weekdayFontSize, weight: .medium, design: .serif))
            .foregroundStyle(theme.tickHour)
        drawWindow(&context, rect: m.weekdayWindow, label: label, theme: theme, m: m)
    }

    /// Fenêtre de montre : pas de bord, seulement l’ombre de la découpe.
    private static func drawWindow(_ context: inout GraphicsContext, rect: CGRect, label: Text,
                                   theme: ClassicLook, m: ClassicMetrics) {
        let style = theme.dateWindow
        let window = Path(roundedRect: rect, cornerRadius: m.windowCornerRadius)
        let topDepth = m.windowTopDepth
        let leftDepth = m.windowLeftDepth
        let lip = m.windowLip
        context.drawLayer { layer in
            layer.clip(to: window)
            layer.fill(window, with: .color(style.disc))
            layer.draw(label, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
            layer.fill(Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: topDepth)),
                       with: .linearGradient(shadowGradient(style, scale: 1),
                                             startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                             endPoint: CGPoint(x: rect.midX, y: rect.minY + topDepth)))
            layer.fill(Path(CGRect(x: rect.minX, y: rect.minY, width: leftDepth, height: rect.height)),
                       with: .linearGradient(shadowGradient(style, scale: 0.7),
                                             startPoint: CGPoint(x: rect.minX, y: rect.midY),
                                             endPoint: CGPoint(x: rect.minX + leftDepth, y: rect.midY)))
            let lipColor = GraphicsContext.Shading.color(style.lip.opacity(style.lipAlpha))
            layer.fill(Path(CGRect(x: rect.minX, y: rect.maxY - lip, width: rect.width, height: lip)),
                       with: lipColor)
            layer.fill(Path(CGRect(x: rect.maxX - lip, y: rect.minY, width: lip, height: rect.height)),
                       with: lipColor)
        }
    }

    /// Ombre qui s’estompe depuis le bord de la découpe, avec une décroissance douce.
    private static func shadowGradient(_ style: DateWindowStyle, scale: Double) -> Gradient {
        let alpha = style.shadowAlpha * scale
        return Gradient(stops: [
            .init(color: style.shadow.opacity(alpha), location: 0),
            .init(color: style.shadow.opacity(alpha * 0.35), location: 0.4),
            .init(color: style.shadow.opacity(0), location: 1)
        ])
    }

    private static func drawSymbol(_ context: inout GraphicsContext, isDay: Bool, theme: ClassicLook, m: ClassicMetrics) {
        var c = context
        c.translateBy(x: 0, y: m.symbolY)
        if isDay {
            c.fill(circle(5.5), with: .color(theme.sun))
            var rays = Path()
            for k in 0..<8 {
                let a = Double(k) * .pi / 4
                rays.move(to: CGPoint(x: 8.5 * sin(a), y: -8.5 * cos(a)))
                rays.addLine(to: CGPoint(x: 12 * sin(a), y: -12 * cos(a)))
            }
            c.stroke(rays, with: .color(theme.sun),
                     style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        } else {
            c.fill(moonPath(), with: .color(theme.moon))
        }
    }

    /// SVG : M2 -9 A9 9 0 0 0 2 9 A12 12 0 0 1 2 -9 Z, reconstruit par points.
    static func moonPath() -> Path {
        var path = Path()
        let steps = 32
        path.move(to: CGPoint(x: 2, y: -9))
        for s in 1...steps {
            let phi = -Double.pi / 2 - Double.pi * Double(s) / Double(steps)
            path.addLine(to: CGPoint(x: 2 + 9 * cos(phi), y: 9 * sin(phi)))
        }
        let cx = 2 + (144.0 - 81.0).squareRoot()
        let start = atan2(9.0, 2 - cx)
        var end = atan2(-9.0, 2 - cx)
        if end < start { end += 2 * .pi }
        for s in 0...steps {
            let phi = start + (end - start) * Double(s) / Double(steps)
            path.addLine(to: CGPoint(x: cx + 12 * cos(phi), y: 12 * sin(phi)))
        }
        path.closeSubpath()
        return path
    }

    private static func drawPivot(_ context: inout GraphicsContext, color: Color, pin: Color, m: ClassicMetrics) {
        context.fill(circle(m.pivotRadius), with: .color(color))
        context.fill(circle(m.pinRadius), with: .color(pin))
    }
}

private nonisolated extension SRGBColor {
    static func mix(_ a: SRGBColor, _ b: SRGBColor, _ t: Double) -> SRGBColor {
        SRGBColor(red: a.red + t * (b.red - a.red),
                  green: a.green + t * (b.green - a.green),
                  blue: a.blue + t * (b.blue - a.blue))
    }
}
