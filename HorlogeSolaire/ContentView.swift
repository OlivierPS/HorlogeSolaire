//
//  ContentView.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 13.12.2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        ClockScreen()
            .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
