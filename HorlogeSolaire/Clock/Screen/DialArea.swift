//
//  DialArea.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Le cadran (un carré centré dans la zone disponible) et, par-dessus, les boutons.
///
/// Deux zones sont distinguées :
/// - le disque du cadran reçoit le tap et le balayage (`contentShape(Circle())`) ;
/// - tout le reste, y compris les coins du carré, relève du tap de l’écran (voir `ClockScreen`).
/// Les boutons sont dans l’`overlay` de la zone entière : ils sont au-dessus du cadran quand ils sont visibles.
///
/// La vue ne modifie aucun état : tout passe par les fermetures (`onTap`, `onStep`, `onReveal`, `onToggle`).
struct DialArea: View {
    let state: ClockState
    let ring: SkyRing
    let secondHand: SecondHandMode
    let dayOfMonth: Int?
    let weekday: Int?
    let numericSeconds: Bool
    let look: DialLook
    /// Le design du slot (`ClockSlot.designID`) ; un identifiant inconnu donne le design par défaut.
    let designID: String
    /// Le jeu d’aiguilles du slot (`ClockSlot.handsID`) ; nil : celui du design.
    let handsID: String?
    let slotID: String
    let slotTitle: String
    /// Opacité du cadran : baisse au retournement du latin « Switching », puis remonte.
    let dialOpacity: Double
    /// Côté d’où arrive le prochain slot (animation de glissement).
    let slideEdge: Edge
    let controlsShown: Bool
    let openPanels: Set<SidePanel>
    let showsChevrons: Bool
    /// Une exploration (lieu ou temps) est active : le bouton ⓘ reste affiché.
    let isExploring: Bool
    /// Tap sur le disque.
    let onTap: () -> Void
    /// Changement de slot : 1 pour le suivant, -1 pour le précédent.
    let onStep: (Int) -> Void
    /// Relance le minuteur d’affichage des contrôles.
    let onReveal: () -> Void
    let onToggle: (SidePanel) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(state: ClockState, ring: SkyRing, secondHand: SecondHandMode,
         dayOfMonth: Int?, weekday: Int?, numericSeconds: Bool = false, look: DialLook, designID: String, handsID: String?,
         slotID: String, slotTitle: String, dialOpacity: Double, slideEdge: Edge,
         controlsShown: Bool, openPanels: Set<SidePanel>, showsChevrons: Bool, isExploring: Bool,
         onTap: @escaping () -> Void, onStep: @escaping (Int) -> Void,
         onReveal: @escaping () -> Void, onToggle: @escaping (SidePanel) -> Void) {
        self.state = state
        self.ring = ring
        self.secondHand = secondHand
        self.dayOfMonth = dayOfMonth
        self.weekday = weekday
        self.numericSeconds = numericSeconds
        self.look = look
        self.designID = designID
        self.handsID = handsID
        self.slotID = slotID
        self.slotTitle = slotTitle
        self.dialOpacity = dialOpacity
        self.slideEdge = slideEdge
        self.controlsShown = controlsShown
        self.openPanels = openPanels
        self.showsChevrons = showsChevrons
        self.isExploring = isExploring
        self.onTap = onTap
        self.onStep = onStep
        self.onReveal = onReveal
        self.onToggle = onToggle
    }

    var body: some View {
        GeometryReader { geo in
            let side = max(0, min(geo.size.width, geo.size.height))
            ZStack {
                DialView(state: state, ring: ring, dayNight: look.dayNight,
                         handsID: handsID, secondHand: secondHand,
                         dayOfMonth: dayOfMonth, weekday: weekday,
                         designID: designID, numericSeconds: numericSeconds)
                    .opacity(dialOpacity)
                    .id(slotID)
                    // Changement de slot : glissement, ou simple fondu si Reduce Motion est actif.
                    .transition(reduceMotion ? .opacity : .push(from: slideEdge))
            }
            .frame(width: side, height: side)
            .clipped()
            .contentShape(Circle())
            .gesture(swipe)
            .onTapGesture { onTap() }
            // VoiceOver : le cadran est un seul élément, avec son nom, l’heure affichée et deux actions.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(slotTitle)
            .accessibilityValue(spokenValue)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityAction(named: "Next Slot") { onStep(1) }
            .accessibilityAction(named: "Previous Slot") { onStep(-1) }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .overlay {
            SlotControls(isVisible: controlsShown,
                         openPanels: openPanels,
                         showsChevrons: showsChevrons,
                         isExploring: isExploring,
                         onPrevious: { onReveal(); onStep(-1) },
                         onNext: { onReveal(); onStep(1) },
                         onSettings: { onToggle(.settings) },
                         onInfo: { onToggle(.details) })
        }
    }

    /// Ce que VoiceOver lit pour le cadran : l’heure affichée, plus le nom de l’heure latine s’il y en a un.
    private var spokenValue: String {
        if state.effectiveStyle != .solar, let latinHour = state.latinHour {
            return "\(state.displayText), \(latinHour.fullName)"
        }
        return state.displayText
    }

    /// Balayage horizontal sur le disque. Il faut un geste net : plus de 60 pt, et au moins deux fois plus
    /// horizontal que vertical, pour ne pas confondre avec un tap ou un défilement.
    private var swipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 60, abs(dx) > 2 * abs(dy) else { return }
                onStep(dx < 0 ? 1 : -1)
            }
    }
}
