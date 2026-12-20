//
//  TrailingSwitchStyle.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI

/// Libellé à gauche, switch aligné à droite (sur macOS, le switch suit sinon directement le libellé).
struct TrailingSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label
                .accessibilityHidden(true)
            Spacer(minLength: 12)
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .labelsHidden()
                .toggleStyle(.switch)
        }
    }
}

extension ToggleStyle where Self == TrailingSwitchStyle {
    static var trailingSwitch: TrailingSwitchStyle { TrailingSwitchStyle() }
}
