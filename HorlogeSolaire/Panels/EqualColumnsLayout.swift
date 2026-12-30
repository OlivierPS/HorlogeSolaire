//
//  EqualColumnsLayout.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import SwiftUI

/// Dispose ses sous-vues en colonnes de largeur égale, rangée après rangée : autant de colonnes que la largeur
/// proposée en permet pour une largeur minimale de cellule. Chaque rangée a la hauteur de sa cellule la plus haute.
/// Comme un `LazyVGrid` adaptatif, mais sans paresse : pour une dizaine de boutons, la mise en page est calculée
/// d’un coup, sans cache ni mesure différée (un conteneur paresseux dans un défilement qui mesure sa propre
/// hauteur peut relancer une mise en page pendant une autre, ce qu’AppKit signale).
struct EqualColumnsLayout: Layout {
    var minimumWidth: CGFloat
    var spacing: CGFloat = 8

    /// La largeur à utiliser : la largeur proposée si elle est finie, sinon la largeur minimale (une colonne).
    private func usableWidth(_ proposal: ProposedViewSize) -> CGFloat {
        guard let width = proposal.width, width.isFinite else { return minimumWidth }
        return width
    }

    private func columnCount(for width: CGFloat) -> Int {
        guard width > 0 else { return 1 }
        return max(1, Int(((width + spacing) / (minimumWidth + spacing)).rounded(.down)))
    }

    private func cellWidth(in width: CGFloat, columns: Int) -> CGFloat {
        (width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
    }

    private func rowHeight(_ row: LayoutSubviews.SubSequence, cell: CGFloat) -> CGFloat {
        row.map { $0.sizeThatFits(ProposedViewSize(width: cell, height: nil)).height }.max() ?? 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = usableWidth(proposal)
        let columns = columnCount(for: width)
        let cell = cellWidth(in: width, columns: columns)
        var total: CGFloat = 0
        var rows = 0
        var index = 0
        while index < subviews.count {
            let end = min(index + columns, subviews.count)
            total += rowHeight(subviews[index..<end], cell: cell)
            rows += 1
            index = end
        }
        return CGSize(width: width, height: total + spacing * CGFloat(max(0, rows - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns = columnCount(for: bounds.width)
        let cell = cellWidth(in: bounds.width, columns: columns)
        var y = bounds.minY
        var index = 0
        while index < subviews.count {
            let end = min(index + columns, subviews.count)
            let row = subviews[index..<end]
            let height = rowHeight(row, cell: cell)
            for (offset, subview) in row.enumerated() {
                subview.place(at: CGPoint(x: bounds.minX + CGFloat(offset) * (cell + spacing), y: y),
                              anchor: .topLeading,
                              proposal: ProposedViewSize(width: cell, height: height))
            }
            y += height + spacing
            index = end
        }
    }
}
