//
//  SecondHandView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI


/// Aiguille des secondes : absente, figée à 12 h, ou en marche à partir de l’instant du tick.
enum SecondHandMode: Equatable {
    case hidden
    case frozen
    case live(Date)
}

/// L’aiguille est dessinée une fois ; elle avance par pas de 6° à chaque seconde pleine, sans animation.
/// L’angle ne dépend que de la date : pas d’état, donc pas de saccade au redimensionnement
/// ni de tour arrière après la veille.
struct SecondHandView: View {
    /// Instant du tick courant ; nil = aiguille figée à 12 h.
    let date: Date?
    /// Couleur de l’aiguille, fournie par le thème du cadran (acier bleui, plus clair sur fond sombre).
    let color: Color

    private var degrees: Double {
        guard let date else { return 0 }
        let second = floor(date.timeIntervalSince1970).truncatingRemainder(dividingBy: 60)
        return second * 6
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 400
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            SecondHandPainter.draw(into: &context, color: color)
        }
        .rotationEffect(.degrees(degrees))
        .animation(nil, value: degrees)
        .shadow(color: Palette.shadow.opacity(0.5), radius: 4, x: 2, y: 3)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private enum SecondHandPainter {
    /// Aiguille pointée vers le haut, en unités du cadran (pivot en 0, 0).
    static func draw(into context: inout GraphicsContext, color: Color) {
        var stem = Path()
        stem.move(to: CGPoint(x: 0, y: 38))
        stem.addLine(to: CGPoint(x: 0, y: -170))
        context.stroke(stem, with: .color(color),
                       style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        context.fill(circle(at: CGPoint(x: 0, y: 30), radius: 4.5), with: .color(color))
        context.fill(circle(at: .zero, radius: 4.5), with: .color(color))
        context.fill(circle(at: .zero, radius: 1.8), with: .color(Palette.dialLow))
    }

    private static func circle(at center: CGPoint, radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                               width: 2 * radius, height: 2 * radius))
    }
}
