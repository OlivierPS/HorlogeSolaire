//
//  GeoNamesCredit.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 20.12.2026.
//


import SwiftUI

struct GeoNamesCredit: View {
    var body: some View {
        Text("City data: [GeoNames](https://www.geonames.org), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Filtered and reformatted for this app.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
