//
//  PaletteSwatches.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI

/// Un nuancier : une grille d’échantillons nommés, chacun posé sur un fond neutre (pour voir les couleurs translucides).
struct PaletteSwatches: View {
    let items: [(name: String, color: Color)]
    var backdrop: Color = Palette.dialLow

    private let columns = [GridItem(.adaptive(minimum: 120), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(items, id: \.name) { item in
                    VStack(spacing: 6) {
                        ZStack {
                            backdrop
                            item.color
                        }
                        .frame(height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
                        Text(verbatim: item.name)
                            .font(.caption2)
                            .foregroundStyle(Palette.textMid)
                    }
                }
            }
            .padding(20)
        }
        .background(Palette.pageBackground)
    }
}

#Preview("Interface and shared colors") {
    PaletteSwatches(items: Palette.all)
        .frame(width: 560, height: 520)
}

#Preview("Classic, light look") {
    PaletteSwatches(items: ClassicLook.light.swatches, backdrop: Color.oklch(0.6, 0, 0))
        .frame(width: 560, height: 640)
}

#Preview("Classic, dark look") {
    PaletteSwatches(items: ClassicLook.dark.swatches, backdrop: Color.oklch(0.6, 0, 0))
        .frame(width: 560, height: 640)
}
