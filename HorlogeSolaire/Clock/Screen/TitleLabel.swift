//
//  TitleLabel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// La ligne d’identité du slot au-dessus du cadran : son nom (s’il en porte un), le lieu affiché et le type d’heure,
/// séparés par un signe estompé (`SlotSummary`). Toujours affichée si l’option « Slot title » est
/// activée, sinon seulement un court instant après un tap sur le cadran ou un changement de slot
/// (la minuterie reste dans `ClockScreen` : elle décide de `isShown`).
/// Deux formes : détaillée (`isDetailed`, après un tap sur le cadran : nom, lieu, type d’heure) et compacte (balayage,
/// option « Slot title » : le nom seul ; sans nom, le lieu hors Home et le type d’heure). Le passage de l’une à
/// l’autre se fait en fondu ; la hauteur ne change pas.
/// Sa hauteur est fixe : le cadran ne bouge pas quand elle apparaît ou disparaît. Si la ligne est trop longue, le
/// lieu disparaît d’abord (il est aussi affiché sous l’horloge, et le type d’heure est ce qu’on perd le plus
/// facilement de vue) ; en dernier recours, la ligne rétrécit un peu, puis le type d’heure est tronqué.
struct TitleLabel: View {
    let summary: SlotSummary
    let isShown: Bool
    /// Vrai : la ligne complète (`parts`) ; faux : la forme compacte (`compactParts`).
    let isDetailed: Bool

    /// Le séparateur entre les éléments, entouré d’espaces demi-cadratins.
    private static let separator = " ◊ "

    @ScaledMetric(relativeTo: .subheadline) private var infoSize = 16
    @ScaledMetric(relativeTo: .subheadline) private var height = 26

    init(summary: SlotSummary, isShown: Bool, isDetailed: Bool = true) {
        self.summary = summary
        self.isShown = isShown
        self.isDetailed = isDetailed
    }

    /// Les éléments de la forme choisie.
    private func parts(withPlace: Bool) -> [String] {
        isDetailed ? summary.parts(withPlace: withPlace) : summary.compactParts(withPlace: withPlace)
    }

    /// Les éléments, séparés par `separator` en gris plus discret que le texte.
    private func line(_ parts: [String]) -> AttributedString {
        var result = AttributedString()
        for (index, part) in parts.enumerated() {
            if index > 0 {
                var separator = AttributedString(Self.separator)
                separator.foregroundColor = Palette.textDim
                result.append(separator)
            }
            result.append(AttributedString(part))
        }
        return result
    }

    private func text(_ parts: [String]) -> some View {
        Text(line(parts))
            .font(.system(size: infoSize))
            .foregroundStyle(Palette.textMid)
            .lineLimit(1)
            .contentTransition(.opacity)
    }

    var body: some View {
        // Par ordre de préférence : tout, à la taille normale ; sans le lieu ; en dernier recours, sans le lieu, la
        // ligne rétrécit un peu puis le type d’heure est tronqué.
        ViewThatFits(in: .horizontal) {
            text(parts(withPlace: true)).fixedSize(horizontal: true, vertical: false)
            text(parts(withPlace: false)).fixedSize(horizontal: true, vertical: false)
            text(parts(withPlace: false)).minimumScaleFactor(0.7).truncationMode(.tail)
        }
        .frame(height: height)
            .opacity(isShown ? 1 : 0)
            .animation(.easeInOut(duration: 0.3), value: isShown)
            .animation(.easeInOut(duration: 0.3), value: isDetailed)
            // Le séparateur n’est pas lu : VoiceOver marque une pause entre les éléments.
            .accessibilityLabel(summary.parts().joined(separator: ", "))
    }
}

#Preview {
    VStack(spacing: 8) {
        TitleLabel(summary: SlotSummary(name: nil, place: nil, timeType: "True solar time"), isShown: true)
        TitleLabel(summary: SlotSummary(name: nil, place: "Lausanne", timeType: "Legal time"), isShown: true)
        TitleLabel(summary: SlotSummary(name: "Mon slot", place: "Tokyo", timeType: "Legal time"), isShown: true)
        TitleLabel(summary: SlotSummary(name: "Un nom de slot assez long pour la place", place: "Saint-Pétersbourg",
                                        timeType: "Mean solar time"), isShown: true)
        TitleLabel(summary: SlotSummary(name: nil, place: nil, timeType: "Hidden"), isShown: false)
    }
    .padding()
    .background(Palette.pageBackground)
}

#Preview("Compacte") {
    VStack(spacing: 8) {
        TitleLabel(summary: SlotSummary(name: nil, place: "Lausanne", timeType: "Solar", placeIsHome: true),
                   isShown: true, isDetailed: false)
        TitleLabel(summary: SlotSummary(name: nil, place: "Tokyo", timeType: "Legal"), isShown: true, isDetailed: false)
        TitleLabel(summary: SlotSummary(name: "Mon slot", place: "Tokyo", timeType: "Legal"),
                   isShown: true, isDetailed: false)
        TitleLabel(summary: SlotSummary(name: nil, place: nil, timeType: "Latin"), isShown: true, isDetailed: false)
    }
    .padding()
    .background(Palette.pageBackground)
}
