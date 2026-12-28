//
//  DialView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI
import SolarCore

struct DialView: View {
    let state: ClockState
    let ring: SkyRing
    let dayNight: DayNightStyle
    var background: DialBackground = .light
    var handStyle: HandStyle = .dauphine
    var secondHand: SecondHandMode = .hidden
    var dayOfMonth: Int? = nil
    var weekday: Int? = nil
    var tickMetrics: TickMetrics = .standard
    /// Phase jour/nuit choisie par l’utilisateur (« Night starts at »), transmise par l’environnement.
    /// Nil : le lever et le coucher (`state.isDaytime`).
    @Environment(\.dialPhase) private var phase
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        let isDaytime = phase?.isDay ?? state.isDaytime
        // Le thème est résolu ici aussi : la trotteuse en reprend la couleur (acier bleui).
        let theme = DialTheme.resolve(background: background, dayNight: dayNight,
                                      isDaytime: isDaytime)
        ZStack {
            Canvas { context, size in
                let scale = min(size.width, size.height) / 400
                context.translateBy(x: size.width / 2, y: size.height / 2)
                context.scaleBy(x: scale, y: scale)
                DialPainter.draw(into: &context, state: state, ring: ring,
                                 dayNight: dayNight, background: background, isDaytime: isDaytime,
                                 dayOfMonth: dayOfMonth, weekday: weekday, handStyle: handStyle,
                                 separators: differentiateWithoutColor, tickMetrics: tickMetrics)
            }
            switch secondHand {
            case .hidden: EmptyView()
            case .frozen: SecondHandView(date: nil, color: theme.secondHand)
            case let .live(date): SecondHandView(date: date, color: theme.secondHand)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private enum DialPainter {
    static let roman = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]

    static func draw(into context: inout GraphicsContext, state: ClockState,
                     ring: SkyRing, dayNight: DayNightStyle, background: DialBackground,
                     isDaytime: Bool?, dayOfMonth: Int?, weekday: Int?, handStyle: HandStyle,
                     separators: Bool, tickMetrics: TickMetrics) {
        let theme = DialTheme.resolve(background: background, dayNight: dayNight,
                                      isDaytime: isDaytime)
        drawBezelAndFace(&context, theme: theme)
        if let tint = theme.dayTint {
            context.fill(circle(184), with: .color(tint))
        }
        // Filets qui encadrent l’anneau et les graduations : retirés sur les cadrans de 24 h
        // (voir `TickMetrics.showsRulesOn24Hour`).
        if state.cycleHours == .twelve || tickMetrics.showsRulesOn24Hour {
            context.stroke(circle(180), with: .color(theme.rule), lineWidth: 0.8)
            context.stroke(circle(166), with: .color(theme.rule), lineWidth: 0.8)
        }
        drawFadingRing(&context, ring: ring, theme: theme, separators: separators)
        drawTicks(&context, state: state, ring: ring, theme: theme, metrics: tickMetrics)
        if state.effectiveStyle != .solar {
            drawNumerals(&context, state: state, theme: theme)
        } else if state.cycleHours == .twentyFour {
            let emphasis = state.hands.hourDeg != nil ? tickMetrics.twoHandsNumerals : tickMetrics.oneHandNumerals
            drawHourNumerals(&context, state: state, hidingThreeOClock: dayOfMonth != nil,
                             emphasis: emphasis, theme: theme)
        }
        if let weekday {
            drawWeekdayWindow(&context, weekday: weekday, theme: theme)
        }
        if let dayOfMonth {
            drawDateWindow(&context, day: dayOfMonth, theme: theme)
        }
        if dayNight == .symbol, let isDay = isDaytime {
            drawSymbol(&context, isDay: isDay, theme: theme)
        }
        let colors = state.isLegalTime ? theme.legalHands : theme.hands
        HandPainter.draw(into: &context, hands: state.hands, colors: colors, style: handStyle)
        drawPivot(&context, color: colors.pivot)
    }

    private static func circle(_ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
    }

    private static func drawBezelAndFace(_ context: inout GraphicsContext, theme: DialTheme) {
        context.fill(circle(192), with: .color(Palette.bezel))
        context.stroke(circle(190), with: .color(Palette.gold), lineWidth: 2)
        drawFace(&context, theme: theme)
    }

    /// Dégradé radial SVG à point focal : cercle de fin en (0, -0.15) de la boîte, rayon 1 ;
    /// foyer en (0.5, 0.4). Boîte englobante = disque de rayon 184 (368 de côté).
    private static func drawFace(_ context: inout GraphicsContext, theme: DialTheme) {
        let hi = theme.faceHigh
        let lo = theme.faceLow
        let focus = CGPoint(x: 0, y: -184 + 0.4 * 368)
        let edge = CGPoint(x: -184, y: -184 - 0.15 * 368)
        let steps = 96
        context.drawLayer { layer in
            layer.clip(to: circle(184))
            layer.fill(circle(184), with: .color(Color(srgb: lo)))
            for i in 0..<steps {
                let t = 1 - Double(i) / Double(steps)
                let center = CGPoint(x: focus.x + t * (edge.x - focus.x),
                                     y: focus.y + t * (edge.y - focus.y))
                let radius = t * 368
                let color = SRGBColor.mix(hi, lo, t)
                let path = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                  width: 2 * radius, height: 2 * radius))
                layer.fill(path, with: .color(Color(srgb: color)))
            }
        }
    }

    /// Dégradé radial SVG à point focal : cercle de fin en (0, -0.15) de la boîte, rayon 1 ;
    /// foyer en (0.5, 0.4). Boîte englobante = disque de rayon 184 (368 de côté).
    private static func drawFace(_ context: inout GraphicsContext) {
        let hi = Palette.dialHighRGB
        let lo = Palette.dialLowRGB
        let focus = CGPoint(x: 0, y: -184 + 0.4 * 368)
        let edge = CGPoint(x: -184, y: -184 - 0.15 * 368)
        let steps = 96
        context.drawLayer { layer in
            layer.clip(to: circle(184))
            layer.fill(circle(184), with: .color(Color(srgb: lo)))
            for i in 0..<steps {
                let t = 1 - Double(i) / Double(steps)
                let center = CGPoint(x: focus.x + t * (edge.x - focus.x),
                                     y: focus.y + t * (edge.y - focus.y))
                let radius = t * 368
                let color = SRGBColor.mix(hi, lo, t)
                let path = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                  width: 2 * radius, height: 2 * radius))
                layer.fill(path, with: .color(Color(srgb: color)))
            }
        }
    }

    private static func drawRing(_ context: inout GraphicsContext, ring: SkyRing, theme: DialTheme) {
        let radius = 173.0
        let style = StrokeStyle(lineWidth: 12, lineCap: .butt, lineJoin: .round)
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

    /// « Differentiate Without Color » : un trait à chaque frontière entre deux zones de l’anneau.
    /// Un liseré sombre sous un trait ivoire reste visible sur toutes les couleurs.
    private static func drawRingSeparators(_ context: inout GraphicsContext, ring: SkyRing) {
        var path = Path()
        for a in ring.arcs {
            for b in ring.arcs where a.zone != b.zone {
                let gap = (b.startDeg - a.endDeg).truncatingRemainder(dividingBy: 360)
                guard abs(gap) < 0.01 || abs(abs(gap) - 360) < 0.01 else { continue }
                let angle = a.endDeg * .pi / 180
                path.move(to: CGPoint(x: 167 * sin(angle), y: -167 * cos(angle)))
                path.addLine(to: CGPoint(x: 179 * sin(angle), y: -179 * cos(angle)))
            }
        }
        context.stroke(path, with: .color(Palette.dialLow),
                       style: StrokeStyle(lineWidth: 2.4, lineCap: .butt))
        context.stroke(path, with: .color(Palette.ivory),
                       style: StrokeStyle(lineWidth: 1, lineCap: .butt))
    }

    /// Anneau et séparateurs, avec l’opacité du fondu « Near twilight ». À 0, rien n’est dessiné ;
    /// à 1, le dessin est celui d’avant. C’est ici que se règle l’effet du fondu selon le cadran.
    private static func drawFadingRing(_ context: inout GraphicsContext, ring: SkyRing,
                                       theme: DialTheme, separators: Bool) {
        guard ring.opacity > 0, !ring.arcs.isEmpty else { return }
        if ring.opacity >= 1 {
            drawRing(&context, ring: ring, theme: theme)
            if separators { drawRingSeparators(&context, ring: ring) }
        } else {
            var faded = context
            faded.opacity = ring.opacity
            drawRing(&faded, ring: ring, theme: theme)
            if separators { drawRingSeparators(&faded, ring: ring) }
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

    private static func drawTicks(_ context: inout GraphicsContext, state: ClockState,
                                  ring: SkyRing, theme: DialTheme, metrics: TickMetrics) {
        let (perHour, hours) = tickScale(for: state)
        let count = perHour * hours
        var hourPath = Path(), plainPath = Path(), dayPath = Path()
        var lightPath = Path(), darkPath = Path()
        for i in 0..<count {
            let isHour = i % perHour == 0
            let isHalf = perHour % 2 == 0 && i % perHour == perHour / 2
            let inner: Double = isHour ? 148 : (isHalf ? 161 : 168)
            let angle = Double(i) * 2 * .pi / Double(count)
            var segment = Path()
            segment.move(to: CGPoint(x: 178 * sin(angle), y: -178 * cos(angle)))
            segment.addLine(to: CGPoint(x: inner * sin(angle), y: -inner * cos(angle)))
            if isHour {
                hourPath.addPath(segment)
            } else if let zone = ring.tickZone(index: i, count: count, hoursPerTurn: hours) {
                if zone == .day {
                    dayPath.addPath(segment)
                } else if Palette.isLightZone(zone) {
                    lightPath.addPath(segment)
                } else {
                    darkPath.addPath(segment)
                }
            } else {
                plainPath.addPath(segment)
            }
        }
        let thin = StrokeStyle(lineWidth: metrics.minuteWidth, lineCap: .butt)
        if ring.opacity >= 1 {
            context.stroke(plainPath, with: .color(theme.tickMinute), style: thin)
            context.stroke(dayPath, with: .color(theme.tickOnDay), style: thin)
            context.stroke(lightPath, with: .color(Palette.tickOnLight), style: thin)
            context.stroke(darkPath, with: .color(Palette.tickOnDark), style: thin)
        } else {
            // Anneau en fondu : les repères suivent. Base neutre, puis couleur de zone avec l’opacité.
            var base = plainPath
            base.addPath(dayPath)
            base.addPath(lightPath)
            base.addPath(darkPath)
            context.stroke(base, with: .color(theme.tickMinute), style: thin)
            var faded = context
            faded.opacity = ring.opacity
            faded.stroke(dayPath, with: .color(theme.tickOnDay), style: thin)
            faded.stroke(lightPath, with: .color(Palette.tickOnLight), style: thin)
            faded.stroke(darkPath, with: .color(Palette.tickOnDark), style: thin)
        }
        let isMinuteTrack = state.cycleHours == .twentyFour && state.hands.hourDeg != nil
        let hourWidth = isMinuteTrack
            ? metrics.fiveMinuteWidth
            : (state.cycleHours == .twentyFour ? metrics.hourWidth24 : metrics.hourWidth12)
        context.stroke(hourPath, with: .color(theme.tickHour),
                       style: StrokeStyle(lineWidth: hourWidth, lineCap: .butt))
    }

    /// 12 h : l’heure n occupe [n-1, n] de τ ; son centre est à (n - 0,5) × 30° de l’origine de l’échelle.
    /// 24 h : deux séries I–XII (jour, puis nuit), centrées à (n - 0,5) × 15° ;
    /// la série de nuit est plus petite et plus discrète.
    private static func drawNumerals(_ context: inout GraphicsContext, state: ClockState,
                                     theme: DialTheme) {
        let offset = state.originDeg * .pi / 180
        let count = state.cycleHours.rawValue
        let is24 = state.cycleHours == .twentyFour
        let radius = is24 ? 130.0 : 126.0
        for i in 0..<count {
            let a = (Double(i) + 0.5) * 2 * .pi / Double(count) + offset
            let point = CGPoint(x: radius * sin(a), y: -radius * cos(a))
            let isNight = i >= 12
            let size = is24 ? (isNight ? 12.0 : 14.0) : 19.0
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
                                         theme: DialTheme) {
        for hour in 0..<24 {
            let degrees = (Double(hour) * 15 + state.originDeg).truncatingRemainder(dividingBy: 360)
            if hidingThreeOClock && abs(degrees - 90) < 0.5 { continue }
            let a = degrees * .pi / 180
            let point = CGPoint(x: 128 * sin(a), y: -128 * cos(a))
            let isMajor = emphasis.isMajor(hour: hour)
            let font = Font.system(size: isMajor ? 15 : (emphasis == .none ? 13 : 12),
                                   weight: isMajor ? .medium : .regular, design: .serif)
            context.draw(Text(String(hour == 0 ? 24 : hour)).font(font).monospacedDigit()
                            .foregroundStyle(theme.tickHour),
                         at: point, anchor: .center)
        }
    }

    /// Quantième classique à 3 h : ouverture entre x = 100 et 140, centrée sur l’axe, à 8 unités
    /// de l’index des heures (extrémité interne en 148). Dessinée avant les aiguilles.
    private static func drawDateWindow(_ context: inout GraphicsContext, day: Int, theme: DialTheme) {
        let label = Text(String(day))
            .font(.system(size: 18, weight: .medium, design: .serif))
            .monospacedDigit()
            .foregroundStyle(theme.tickHour)
        drawWindow(&context, rect: CGRect(x: 100, y: -13, width: 40, height: 26), label: label, theme: theme)
    }

    /// Jour de la semaine, à gauche du quantième : même fenêtre, de x = 50 à 96 (4 unités d’écart).
    private static func drawWeekdayWindow(_ context: inout GraphicsContext, weekday: Int, theme: DialTheme) {
        let label = Text(DialDateText.shortWeekday(weekday).uppercased())
            .font(.system(size: 14, weight: .medium, design: .serif))
            .foregroundStyle(theme.tickHour)
        drawWindow(&context, rect: CGRect(x: 50, y: -13, width: 46, height: 26), label: label, theme: theme)
    }

    /// Fenêtre de montre : pas de bord, seulement l’ombre de la découpe.
    private static func drawWindow(_ context: inout GraphicsContext, rect: CGRect, label: Text,
                                   theme: DialTheme) {
        let style = theme.dateWindow
        let window = Path(roundedRect: rect, cornerRadius: 2.5)
        let topDepth = 7.0
        let leftDepth = 5.0
        let lip = 0.9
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

    private static func drawSymbol(_ context: inout GraphicsContext, isDay: Bool, theme: DialTheme) {
        var c = context
        c.translateBy(x: 0, y: 92)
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

    private static func drawSymbol(_ context: inout GraphicsContext, isDay: Bool) {
        var c = context
        c.translateBy(x: 0, y: 92)
        if isDay {
            c.fill(circle(5.5), with: .color(Palette.gold))
            var rays = Path()
            for k in 0..<8 {
                let a = Double(k) * .pi / 4
                rays.move(to: CGPoint(x: 8.5 * sin(a), y: -8.5 * cos(a)))
                rays.addLine(to: CGPoint(x: 12 * sin(a), y: -12 * cos(a)))
            }
            c.stroke(rays, with: .color(Palette.gold),
                     style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        } else {
            c.fill(moonPath(), with: .color(Palette.symbolMoon))
        }
    }

    /// SVG : M2 -9 A9 9 0 0 0 2 9 A12 12 0 0 1 2 -9 Z, reconstruit par points.
    private static func moonPath() -> Path {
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

    private static func drawPivot(_ context: inout GraphicsContext, color: Color) {
        context.fill(circle(8), with: .color(color))
        context.fill(circle(3), with: .color(Palette.dialLow))
    }
}

private extension SRGBColor {
    static func mix(_ a: SRGBColor, _ b: SRGBColor, _ t: Double) -> SRGBColor {
        SRGBColor(red: a.red + t * (b.red - a.red),
                  green: a.green + t * (b.green - a.green),
                  blue: a.blue + t * (b.blue - a.blue))
    }
}

#Preview("Dauphine, gold") {
    previewDial(.trueSolar, hands: .dauphine)
}

#Preview("Breguet, gold") {
    previewDial(.trueSolar, hands: .breguet)
}

#Preview("Breguet, silver (legal)") {
    previewDial(.legal, hands: .breguet)
}

@MainActor
private func previewDial(_ dial: TimeType, hands: HandStyle) -> some View {
    let place = PlaceRecord.greenwich
    let input = ClockInput(instant: .now, longitudeDeg: place.longitudeDeg, latitudeDeg: place.latitudeDeg,
                           timeZone: place.timeZone ?? .gmt, timeType: dial)
    let state = ClockCalculator.state(for: input)
    let ring = SkyRingCalculator.ring(for: state, input: input,
                                      config: SkyRingConfig(visibility: .always), isExploring: false)
    return DialView(state: state, ring: ring, dayNight: .symbol, handStyle: hands,
                    dayOfMonth: ClockCalculator.dayOfMonth(for: state, input: input),
                    weekday: ClockCalculator.weekday(for: state, input: input))
        .padding(24)
        .frame(width: 480, height: 480)
        .background(Palette.pageBackground)
}
