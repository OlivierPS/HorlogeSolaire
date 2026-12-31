//
//  TimeType+Hands.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


extension TimeType {
    /// Le nombre d’aiguilles est un réglage seulement pour les solaires de 24 h (une aiguille, ou deux).
    /// Le latin n’a qu’un index, et un solaire de 12 h a toujours deux aiguilles.
    public func allowsTwoHandsChoice(cycleHours: CycleHours) -> Bool {
        self != .latin && cycleHours == .twentyFour
    }
}
