//
//  ShowSlotAction.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// L’action « afficher ce slot dans cette fenêtre », fournie par `ClockScreen` et utilisée par la liste
/// des slots actifs (onglet Slots). Elle se déclare toujours égale à elle-même : `ClockScreen` la recrée
/// à chaque seconde (le `TimelineView`), et SwiftUI ne doit pas en conclure que l’environnement a changé
/// (ce qui recalculerait toutes les vues qui la lisent).
struct ShowSlotAction: Equatable {
    let run: (ClockSlot) -> Void

    static func == (lhs: ShowSlotAction, rhs: ShowSlotAction) -> Bool { true }

    func callAsFunction(_ slot: ClockSlot) { run(slot) }
}

private struct ShowSlotKey: EnvironmentKey {
    static var defaultValue: ShowSlotAction { ShowSlotAction { _ in } }
}

extension EnvironmentValues {
    var showSlot: ShowSlotAction {
        get { self[ShowSlotKey.self] }
        set { self[ShowSlotKey.self] = newValue }
    }
}
