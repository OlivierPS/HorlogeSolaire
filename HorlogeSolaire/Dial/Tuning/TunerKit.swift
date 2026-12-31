//
//  TunerKit.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 31.12.2026.
//

#if DEBUG
import SwiftUI
#if canImport(AppKit)
import AppKit
#else
import UIKit
#endif

/// Les éléments communs des outils de réglage des designs (aperçus Xcode seulement, absents de l’app livrée) : un cadran
/// zoomable à côté d’une colonne de contrôles, des curseurs avec leur champ de saisie, la copie du code Swift.
/// Les textes sont `verbatim` : ils n’entrent pas dans le catalogue de chaînes de l’app.

/// Une ligne « titre, curseur, champ de saisie » : le curseur et le champ modifient la même valeur. Une valeur tapée peut
/// sortir de la plage du curseur.
struct TunerSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double

    init(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, step: Double = 0.1) {
        self.title = title
        self._value = value
        self.range = range
        self.step = step
    }

    var body: some View {
        HStack {
            Text(verbatim: title).frame(width: 140, alignment: .leading)
            Slider(value: $value, in: range, step: step)
            TextField(String(), value: $value, format: .number.precision(.fractionLength(0...2)))
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 64)
        }
    }
}

/// Un titre de groupe de contrôles.
struct TunerHeader: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(verbatim: title).font(.headline).padding(.top, 8)
    }
}

enum TunerPasteboard {
    static func copy(_ text: String) {
        #if canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
    }
}

/// La mise en page d’un outil : le cadran à gauche, dans une zone de taille fixe où il défile s’il dépasse (le zoom agrandit
/// le cadran, pas la fenêtre), et les contrôles à droite, sous un curseur de zoom. À montrer avec
/// `traits: .fixedLayout(width: 1320, height: 860)`.
struct TunerScaffold<Dial: View, Controls: View>: View {
    @State private var zoom = 1.8
    private let dial: Dial
    private let controls: Controls

    init(@ViewBuilder dial: () -> Dial, @ViewBuilder controls: () -> Controls) {
        self.dial = dial()
        self.controls = controls()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            ScrollView([.horizontal, .vertical]) {
                dial.frame(width: 440 * zoom, height: 440 * zoom)
            }
            .frame(width: 860, height: 820)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    TunerSlider("Zoom", $zoom, 0.8...3)
                    controls
                }
            }
            .frame(width: 400, height: 820)
        }
        .padding(16)
        .frame(width: 1320, height: 860)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
    }
}

/// Un nombre pour du code Swift : trois décimales au plus, sans zéros inutiles.
func tunerNumber(_ value: Double) -> String {
    var text = String(format: "%.3f", value)
    while text.contains(".") && text.hasSuffix("0") { text.removeLast() }
    if text.hasSuffix(".") { text.removeLast() }
    return text == "-0" ? "0" : text
}
#endif
