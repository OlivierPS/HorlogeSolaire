//
//  PanelStyle.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI

extension View {
    /// Fond, bordure et marges communs aux panneaux latéraux.
    func panelStyle() -> some View {
        self
            .foregroundStyle(Palette.ivory)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.bezel.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.rule, lineWidth: 1))
    }

    func panelTitle() -> some View {
        self
            .font(.footnote.weight(.medium))
            .foregroundStyle(Palette.textDim)
    }

    /// Contenu qui défile dans un panneau. L’ascenseur se place dans la marge du panneau (15 pt, la largeur
    /// d’un rail macOS) et non par-dessus le contenu, qui garde la même largeur qu’en mode sans défilement.
    func panelScrolling() -> some View {
        ScrollView { self.padding(.trailing, 15) }
            .scrollBounceBehavior(.basedOnSize)
            .padding(.trailing, -15)
    }

    /// Comme `panelScrolling()`, mais le panneau garde la hauteur de son contenu tant que la place suffit :
    /// il ne défile que si la hauteur proposée est inférieure. Une seule branche de la hiérarchie existe
    /// dans les deux cas, donc l’état des vues du contenu (saisies, sections ouvertes) n’est jamais perdu
    /// quand la hauteur change, ce que ferait un `ViewThatFits` entre deux versions.
    func panelFitScrolling() -> some View {
        modifier(PanelFitScrolling())
    }
}

/// Mesure la hauteur naturelle du contenu, dans le défilement, et plafonne le défilement à cette hauteur.
private struct PanelFitScrolling: ViewModifier {
    /// nil tant que le contenu n’a pas été mesuré (le défilement prend alors toute la hauteur proposée).
    @State private var contentHeight: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Fait défiler le contenu ; une seule instance pendant toute la vie du panneau (voir `PanelScroller`).
    @State private var scroller = PanelScroller()

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                content
                    .padding(.trailing, 15)
                    .onGeometryChange(for: CGFloat.self) { ceil($0.size.height) } action: { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .padding(.trailing, -15)
            .frame(maxHeight: contentHeight)
            .environment(\.panelScroll, scroller)
            .onAppear { scroller.attach(proxy) }
            .onChange(of: reduceMotion, initial: true) { _, reduced in scroller.reducesMotion = reduced }
        }
    }
}

/// Fait défiler le panneau jusqu’à la vue repérée par `.id(_:)`, placée en haut. Sans effet quand le contenu
/// tient dans la hauteur du panneau. Fourni par `panelFitScrolling()` ; ailleurs, l’instance par défaut ne fait rien.
/// C’est une classe, et non une fermeture : une valeur d’environnement doit être comparable, sinon ses
/// dépendants sont recalculés à chaque mise à jour (ici, chaque seconde).
@MainActor
final class PanelScroller {
    var reducesMotion = false
    private var proxy: ScrollViewProxy?

    func attach(_ proxy: ScrollViewProxy) {
        self.proxy = proxy
    }

    func callAsFunction(_ id: AnyHashable) {
        withAnimation(reducesMotion ? nil : .easeInOut(duration: 0.25)) {
            proxy?.scrollTo(id, anchor: .top)
        }
    }
}

extension PanelScroller {
    /// Instance par défaut de l’environnement : créée une seule fois, elle ne fait rien.
    static let inert = PanelScroller()
}

extension EnvironmentValues {
    @Entry var panelScroll = PanelScroller.inert
}

/// Croix de fermeture d'un panneau : 28 pt visibles, zone tactile de 44 pt.
struct PanelCloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.textMid)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Palette.bezel.opacity(0.7)))
                .overlay(Circle().stroke(Palette.rule, lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(-8)
        .accessibilityLabel("Close")
    }
}

#Preview("Défilement ajusté : contenu long") {
    VStack(alignment: .leading, spacing: 8) {
        ForEach(0..<30, id: \.self) { Text(verbatim: "Ligne \($0)") }
    }
    .foregroundStyle(Palette.ivory)
    .panelFitScrolling()
    .border(Palette.gold)
    .frame(width: 300, height: 400)
    .padding()
    .background(Palette.pageBackground)
}

#Preview("Défilement ajusté : contenu court") {
    VStack(alignment: .leading, spacing: 8) {
        ForEach(0..<3, id: \.self) { Text(verbatim: "Ligne \($0)") }
    }
    .foregroundStyle(Palette.ivory)
    .panelFitScrolling()
    .border(Palette.gold)
    .frame(width: 300, height: 400, alignment: .top)
    .padding()
    .background(Palette.pageBackground)
}
