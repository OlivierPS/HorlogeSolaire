//
//  DialControls.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import SwiftUI

struct DialControls: View {
    let isVisible: Bool
    let openPanel: SidePanel?
    /// Faux quand un seul cadran est actif : il n’y a plus de cadran voisin.
    var showsChevrons = true
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onSettings: () -> Void
    let onInfo: () -> Void

    var body: some View {
        ZStack {
            HStack {
                controlButton("chevron.left", label: "Previous Dial",
                              visible: isVisible && showsChevrons, action: onPrevious)
                Spacer()
                controlButton("chevron.right", label: "Next Dial",
                              visible: isVisible && showsChevrons, action: onNext)
            }
            VStack {
                HStack {
                    controlButton("info",
                                  label: openPanel == .details ? "Hide Details" : "Show Details",
                                  visible: isVisible || openPanel == .details, action: onInfo)
                    Spacer()
                    controlButton("gearshape",
                                  label: openPanel == .settings ? "Close settings" : "Settings",
                                  visible: isVisible || openPanel == .settings, action: onSettings)
                }
                Spacer()
            }
        }
        .padding(8)
        .animation(.easeInOut(duration: 0.25), value: isVisible)
        .animation(.easeInOut(duration: 0.25), value: openPanel)
    }

    private func controlButton(_ symbol: String, label: LocalizedStringKey, visible: Bool,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Palette.ivory)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Palette.bezel.opacity(0.7)))
                .overlay(Circle().stroke(Palette.rule, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .opacity(visible ? 1 : 0)
        .allowsHitTesting(visible)
    }
}

#Preview {
    DialControls(isVisible: true, openPanel: nil,
                 onPrevious: {}, onNext: {}, onSettings: {}, onInfo: {})
        .frame(width: 400, height: 300)
        .background(Palette.pageBackground)
}
