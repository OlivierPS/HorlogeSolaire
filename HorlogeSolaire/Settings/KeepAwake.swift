//
//  KeepAwake.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 17.12.2026.
//


import SwiftUI
#if os(macOS)
import IOKit.pwr_mgt
#endif

@MainActor
enum KeepAwake {
    #if os(macOS)
    private static var assertionID: IOPMAssertionID = 0
    #endif

    static func set(_ enabled: Bool) {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = enabled
        #elseif os(macOS)
        if enabled, assertionID == 0 {
            IOPMAssertionCreateWithName(
                kIOPMAssertionTypeNoDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Analog Solar Clock" as CFString,
                &assertionID)
        } else if !enabled, assertionID != 0 {
            IOPMAssertionRelease(assertionID)
            assertionID = 0
        }
        #endif
    }
}
