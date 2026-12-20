//
//  PaletteSwatches.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI

struct PaletteSwatches: View {
    private let columns = [GridItem(.adaptive(minimum: 120), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Palette.all, id: \.name) { item in
                    VStack(spacing: 6) {
                        ZStack {
                            Palette.dialLow
                            item.color
                        }
                        .frame(height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
                        Text(item.name)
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

#Preview {
    PaletteSwatches()
        .frame(width: 560, height: 520)
}
