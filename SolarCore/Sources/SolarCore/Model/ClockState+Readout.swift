//
//  ClockState+Readout.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 30.12.2026.
//

import Foundation

extension ClockState {
    /// Le texte de la lecture de l’heure : « HH:mm », ou « HH:mm:ss » si `withSeconds` et si le cadran affiche
    /// l’heure légale. Seule l’heure légale est exacte à la seconde : les heures solaires reposent sur des
    /// approximations (équation du temps), donc leurs secondes ne sont jamais proposées.
    public func readoutText(withSeconds: Bool) -> String {
        withSeconds && isLegalTime ? hms(quantizedSeconds) : displayText
    }
}
