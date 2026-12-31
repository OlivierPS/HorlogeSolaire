//
//  ZeroPositionChoices.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation

extension TimeType {
    /// Le zéro est un réglage seulement pour le latin de 12 h (lever en haut ou en bas)
    /// et pour les solaires de 24 h (00:00 en haut ou en bas). Ailleurs, il est imposé.
    public func allowsZeroPositionChoice(cycleHours: CycleHours) -> Bool {
        (self == .latin) == (cycleHours == .twelve)
    }

    /// Les positions du zéro proposées dans Look ; vide là où le zéro est imposé
    /// (voir `allowsZeroPositionChoice`).
    public func zeroChoices(cycleHours: CycleHours) -> [ZeroPosition] {
        guard allowsZeroPositionChoice(cycleHours: cycleHours) else { return [] }
        return self == .latin ? [.top, .bottom, .switching] : [.top, .bottom]
    }

    /// La position que le sélecteur affiche : la position enregistrée si elle est proposée, sinon « bottom ».
    /// La valeur enregistrée n’est pas touchée : « switching » reste enregistré sur un solaire de 24 h
    /// (le calcul l’ignore, voir `ClockInput.init(…timeType:layout:)`) et revient avec le latin de 12 h.
    /// Là où le choix existe, le repli du calcul est toujours « bottom » (`ClockInput.resolvedZeroPosition`
    /// pour le solaire de 24 h ; `?? .bottom` pour le latin de 12 h).
    public func shownZeroPosition(stored: ZeroPosition, cycleHours: CycleHours) -> ZeroPosition {
        zeroChoices(cycleHours: cycleHours).contains(stored) ? stored : .bottom
    }
}
