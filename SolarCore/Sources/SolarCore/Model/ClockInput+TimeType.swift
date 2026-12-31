//
//  ClockInput+TimeType.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


import Foundation

extension ClockInput {
    /// Entrée du calcul pour un type d’heure. Sans `layout`, la mise en page est celle d’origine : 12 h, 12 en haut pour les solaires,
    /// heure latine 0 en bas pour le latin.
    public init(instant: Date, longitudeDeg: Double, latitudeDeg: Double?, timeZone: TimeZone,
                timeType: TimeType, layout: DialLayout = DialLayout()) {
        let zero: ZeroPosition?
        if timeType == .latin {
            zero = layout.cycleHours == .twentyFour ? nil : (layout.zeroPosition ?? .bottom)
        } else {
            // « Switching » n’existe que pour le latin de 12 h.
            zero = layout.zeroPosition == .switching ? nil : layout.zeroPosition
        }
        self.init(instant: instant, longitudeDeg: longitudeDeg, latitudeDeg: latitudeDeg,
                  timeZone: timeZone, style: timeType.style,
                  solarMode: timeType.solarMode, usesLegalTime: timeType.usesLegalTime,
                  cycleHours: layout.cycleHours, zeroPosition: zero,
                  minuteHand: layout.minuteHand && timeType.style == .solar)
    }
}
