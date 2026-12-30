//
//  TitleLabel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// La ligne d’identité du slot au-dessus du cadran : son nom (s’il en porte un), le lieu affiché et le type d’heure,
/// séparés par une puce estompée (`ClockSlot.summaryParts`). Toujours affichée si l’option « Slot name » est
/// activée, sinon seulement un court instant après un tap sur le cadran ou un changement de slot
/// (la minuterie reste dans `ClockScreen` : elle décide de `isShown`).
/// Sa hauteur est fixe : le cadran ne bouge pas quand elle apparaît ou disparaît. Si la ligne est trop longue,
/// elle rétrécit un peu, puis le type d’heure (dernier élément) est tronqué en premier.
struct TitleLabel: View {
    let parts: [String]
    let isShown: Bool

    /// Le séparateur entre les éléments, entouré d’espaces. Pour essayer « ◆ » ou « ~ » : cette seule ligne à changer.
    private static let separator = " ◊ "

    @ScaledMetric(relativeTo: .subheadline) private var infoSize = 16
    @ScaledMetric(relativeTo: .subheadline) private var height = 26

    init(parts: [String], isShown: Bool) {
        self.parts = parts
        self.isShown = isShown
    }

    /// Les éléments, séparés par `separator` en gris plus discret que le texte.
    private var line: AttributedString {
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

    var body: some View {
        Text(line)
            .font(.system(size: infoSize))
            .foregroundStyle(Palette.textMid)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .truncationMode(.tail)
            .frame(height: height)
            .opacity(isShown ? 1 : 0)
            .animation(.easeInOut(duration: 0.3), value: isShown)
            // Le séparateur n’est pas lu : VoiceOver marque une pause entre les éléments.
            .accessibilityLabel(parts.joined(separator: ", "))
    }
}

#Preview {
    VStack(spacing: 8) {
        TitleLabel(parts: ["True solar time"], isShown: true)
        TitleLabel(parts: ["Lausanne", "Legal time"], isShown: true)
        TitleLabel(parts: ["Mon slot", "Tokyo", "Legal time"], isShown: true)
        TitleLabel(parts: ["Hidden"], isShown: false)
    }
    .padding()
    .background(Palette.pageBackground)
}
