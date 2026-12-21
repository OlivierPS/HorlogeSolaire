//
//  AboutView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import SwiftUI

/// Rangée « About » du panneau Look (iOS et iPadOS) : ouvre la feuille d’informations.
struct AboutRow: View {
    @State private var isShown = false

    var body: some View {
        HStack {
            Button { isShown = true } label: {
                Label("About", systemImage: "info.circle")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(Palette.gold)
            .fixedSize()
            Spacer(minLength: 8)
            Text(verbatim: AboutInfo.version)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(Palette.textDim)
        }
        .sheet(isPresented: $isShown) { AboutView() }
    }
}

/// Nom, version, copyright et crédits.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(verbatim: AboutInfo.appName)
                    .font(.title2.weight(.semibold))
                Text(verbatim: AboutInfo.versionText)
                    .font(.footnote)
                    .foregroundStyle(Palette.textDim)
                Text(verbatim: AboutInfo.copyright)
                    .font(.footnote)
                    .foregroundStyle(Palette.textDim)
            }
            GeoNamesCredit()
                .multilineTextAlignment(.center)
            Button("Close") { dismiss() }
                .buttonStyle(.bordered)
                .tint(Palette.gold)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
    }
}

#Preview {
    AboutView()
}
