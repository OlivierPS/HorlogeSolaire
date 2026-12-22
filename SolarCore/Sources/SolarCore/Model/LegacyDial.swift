//
//  LegacyDial.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 22.12.2026.
//


//
//  LegacyDial.swift
//  SolarCore
//

import Foundation

/// Les quatre anciens cadrans latins, fusionnés en `DialKind.latin` (migration des réglages enregistrés).
public enum LegacyDial {
    /// Anciens identifiants, dans l’ancien ordre.
    public static let latinRawValues = [
        "latinIndexZeroBottom", "latinIndexZeroTop",
        "latinTwoHandsZeroBottom", "latinTwoHandsZeroTop"
    ]

    /// Position de l’heure 0 d’un ancien identifiant latin ; nil pour tout autre identifiant.
    public static func zeroPosition(forLatinRawValue raw: String) -> ZeroPosition? {
        switch raw {
        case "latinIndexZeroBottom", "latinTwoHandsZeroBottom": .bottom
        case "latinIndexZeroTop", "latinTwoHandsZeroTop": .top
        default: nil
        }
    }

    /// Zéro à reprendre : celui de l’ancien cadran latin affiché en dernier ; sinon celui du premier
    /// ancien cadran latin encore actif ; sinon en bas (valeur d’origine du cadran latin).
    public static func latinZeroPosition(displayed: String?, disabled: Set<String>) -> ZeroPosition {
        if let displayed, let zero = zeroPosition(forLatinRawValue: displayed) { return zero }
        let firstActive = latinRawValues.first { !disabled.contains($0) }
        return firstActive.flatMap { zeroPosition(forLatinRawValue: $0) } ?? .bottom
    }

    /// Le cadran latin est désactivé seulement si les quatre anciens l’étaient.
    public static func latinIsDisabled(_ disabled: Set<String>) -> Bool {
        latinRawValues.allSatisfy { disabled.contains($0) }
    }
}
