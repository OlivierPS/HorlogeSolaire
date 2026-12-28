//
//  PlaceLabel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// Nom du lieu ; jumelles et or quand le lieu est exploré.
struct PlaceLabel: View {
    let label: String
    let isExploring: Bool

    @ScaledMetric(relativeTo: .footnote) private var labelSize = 14
    @ScaledMetric(relativeTo: .caption2) private var iconSize = 12

    init(label: String, isExploring: Bool) {
        self.label = label
        self.isExploring = isExploring
    }

    var body: some View {
        HStack(spacing: 4) {
            if isExploring {
                Image(systemName: "binoculars")
                    .font(.system(size: iconSize))
            }
            Text(label)
        }
        .font(.system(size: labelSize))
        .foregroundStyle(isExploring ? Palette.gold : Palette.textDim)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

#Preview {
    VStack(spacing: 8) {
        PlaceLabel(label: "Lausanne", isExploring: false)
        PlaceLabel(label: "Tokyo", isExploring: true)
    }
    .padding()
    .background(Palette.pageBackground)
}
