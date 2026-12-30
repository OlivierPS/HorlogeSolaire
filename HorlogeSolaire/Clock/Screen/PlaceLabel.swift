//
//  PlaceLabel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// Nom du lieu, dernière ligne de la colonne. Lisible comme les autres informations (taille de `infoSize`, demi-gras) ;
/// une épingle quand le slot a son propre lieu ; jumelles et or quand le lieu est exploré.
struct PlaceLabel: View {
    let label: String
    let isExploring: Bool
    /// Vrai si le slot a son propre lieu (il ne suit pas Home).
    let isFixed: Bool

    @ScaledMetric(relativeTo: .subheadline) private var labelSize = 20
    @ScaledMetric(relativeTo: .caption2) private var iconSize = 12

    init(label: String, isExploring: Bool, isFixed: Bool = false) {
        self.label = label
        self.isExploring = isExploring
        self.isFixed = isFixed
    }

    var body: some View {
        HStack(spacing: 5) {
            if isExploring {
                Image(systemName: "binoculars")
                    .font(.system(size: iconSize))
            } else if isFixed {
                Image(systemName: "pin.fill")
                    .font(.system(size: iconSize))
                    .accessibilityHidden(true)
            }
            Text(label)
        }
        .font(.system(size: labelSize, weight: .semibold))
        .foregroundStyle(isExploring ? Palette.gold : Palette.textMid)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

#Preview {
    VStack(spacing: 8) {
        PlaceLabel(label: "Lausanne", isExploring: false)
        PlaceLabel(label: "Tokyo", isExploring: false, isFixed: true)
        PlaceLabel(label: "Tokyo", isExploring: true)
    }
    .padding()
    .background(Palette.pageBackground)
}
