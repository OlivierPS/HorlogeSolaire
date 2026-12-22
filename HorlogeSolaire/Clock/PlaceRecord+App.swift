//
//  PlaceRecord+App.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

extension PlaceRecord {
    /// Nom du lieu, sinon ses coordonnées.
    var label: String {
        name ?? coordinatesText
    }

    var coordinatesText: String {
        CoordinateFormat.latitudeLongitude(latitudeDeg: latitudeDeg, longitudeDeg: longitudeDeg)
    }

    func input(at instant: Date, dial: DialKind, night: NightSetting,
               layout: DialLayout = DialLayout()) -> ClockInput {
        ClockInput(instant: instant, longitudeDeg: longitudeDeg, latitudeDeg: latitudeDeg,
                   timeZone: timeZone ?? .current, night: night, dial: dial, layout: layout)
    }
}

extension PlaceSlot {
    var title: LocalizedStringKey {
        switch self {
        case .main: "Main location"
        case .second: "Location 2"
        case .third: "Location 3"
        case .fourth: "Location 4"
        case .fifth: "Location 5"
        }
    }
}
