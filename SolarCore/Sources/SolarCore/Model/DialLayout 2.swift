//
//  DialLayout 2.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 22.12.2026.
//


/// Options de mise en page d’un cadran, choisies par l’utilisateur (voir `ClockInput.init(…dial:layout:)`).
public struct DialLayout: Sendable, Equatable {
    public var cycleHours: CycleHours
    /// Nil : l’origine habituelle du cadran. Ignorée pour le latin de 24 h (toujours à gauche).
    public var zeroPosition: ZeroPosition?
    /// Seconde aiguille (minutes), pour les cadrans solaires de 24 h seulement.
    public var minuteHand: Bool

    public init(cycleHours: CycleHours = .twelve, zeroPosition: ZeroPosition? = nil, minuteHand: Bool = false) {
        self.cycleHours = cycleHours
        self.zeroPosition = zeroPosition
        self.minuteHand = minuteHand
    }
}
