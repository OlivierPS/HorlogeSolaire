//
//  ActiveDialsList.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


//
//  ActiveDialsList.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import SwiftUI
import SolarCore

/// Liste des cadrans, chacun activable ou désactivable. Le dernier cadran actif ne peut pas être désactivé.
struct ActiveDialsList: View {
    @AppStorage(EnabledDials.key) private var disabledRaw = ""

    var body: some View {
        let disabled = EnabledDials.parse(disabledRaw)
        let activeCount = DialKind.allCases.count - disabled.count
        SettingsField("Active dials") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(DialKind.allCases, id: \.self) { dial in
                    Toggle(dial.listTitle, isOn: binding(for: dial))
                        .disabled(!disabled.contains(dial) && activeCount <= 1)
                }
            }
            .toggleStyle(.trailingSwitch)
            .tint(Palette.gold)
        }
    }

    private func binding(for dial: DialKind) -> Binding<Bool> {
        Binding(
            get: { !EnabledDials.parse(disabledRaw).contains(dial) },
            set: { on in
                var set = EnabledDials.parse(disabledRaw)
                if on { set.remove(dial) } else { set.insert(dial) }
                disabledRaw = EnabledDials.encode(set)
            })
    }
}

private extension DialKind {
    var listTitle: LocalizedStringKey {
        switch self {
        case .trueSolar: "True solar time"
        case .meanSolar: "Mean solar time"
        case .legal: "Legal time"
        case .latinIndexZeroBottom: "Latin, index, 0:00 at bottom"
        case .latinIndexZeroTop: "Latin, index, 0:00 at top"
        case .latinTwoHandsZeroBottom: "Latin, two hands, 0:00 at bottom"
        case .latinTwoHandsZeroTop: "Latin, two hands, 0:00 at top"
        }
    }
}
