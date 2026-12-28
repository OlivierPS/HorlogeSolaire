//
//  TitleLabel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI

/// Nom du slot au-dessus du cadran. Toujours affiché si l’option Description est activée,
/// sinon seulement un court instant après un tap sur le cadran ou un changement de slot
/// (la minuterie reste dans `ClockScreen` : elle décide de `isShown`).
/// Sa hauteur est fixe : le cadran ne bouge pas quand il apparaît ou disparaît.
struct TitleLabel: View {
    let title: String
    let isShown: Bool

    @ScaledMetric(relativeTo: .subheadline) private var infoSize = 16
    @ScaledMetric(relativeTo: .subheadline) private var height = 26

    init(title: String, isShown: Bool) {
        self.title = title
        self.isShown = isShown
    }

    var body: some View {
        Text(title)
            .font(.system(size: infoSize))
            .foregroundStyle(Palette.textMid)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(height: height)
            .opacity(isShown ? 1 : 0)
            .animation(.easeInOut(duration: 0.3), value: isShown)
    }
}

#Preview {
    VStack(spacing: 8) {
        TitleLabel(title: "True solar time", isShown: true)
        TitleLabel(title: "Hidden", isShown: false)
    }
    .padding()
    .background(Palette.pageBackground)
}
