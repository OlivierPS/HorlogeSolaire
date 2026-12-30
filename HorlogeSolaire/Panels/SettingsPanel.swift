//
//  SettingsPanel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Les onglets du panneau Settings.
enum SettingsTab: String, CaseIterable {
    /// Tout ce qui règle l’affichage du slot affiché (apparence et informations).
    case appearance
    /// Les slots : liste et activation.
    case slots
    /// Lieu et temps explorés, temporaires.
    case explore
    /// Réglages de toute l’app.
    case app

    var title: LocalizedStringKey {
        switch self {
        case .appearance: "Look"
        case .explore: "Explore"
        case .slots: "Slots"
        case .app: "Settings"
        }
    }
}

extension SettingsTab {
    /// Hauteur dont les panneaux ont besoin pour que Details accompagne Settings en exploration :
    /// Details (environ 340 pt) plus la hauteur utile de l’onglet. Un onglet plus long défile.
    /// Valeurs provisoires, estimées d’après l’ancien découpage en onglets.
    var panelsNeededHeight: CGFloat {
        switch self {
        case .appearance: 1270
        case .explore: 1360
        case .slots: 620
        case .app: 900
        }
    }
}


/// Réglages, répartis en onglets.
struct SettingsPanel: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Le slot affiché dans cette fenêtre : c’est lui que l’onglet Look modifie.
    let slot: ClockSlot
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?
    @Binding var timeExploration: TimeExploration?
    let timeZone: TimeZone
    @Binding var tab: SettingsTab

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            tabSelector
            tabContent.panelFitScrolling()
        }
        .panelStyle()
        // Le panneau a une largeur de 300 pt en écran large : on limite la croissance du texte.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// Onglets : sélecteur segmenté, ou menu quand le texte est très grand (les segments se tronqueraient).
    @ViewBuilder
    private var tabSelector: some View {
        let picker = Picker("Settings section", selection: $tab) {
            ForEach(SettingsTab.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .labelsHidden()
        if typeSize.isAccessibilitySize {
            picker.pickerStyle(.menu)
        } else {
            picker.pickerStyle(.segmented)
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .appearance:
            AppearanceSettings(slot: slot)
        case .explore:
            ExploreSettings(memory: $memory, exploration: $exploration,
                            timeExploration: $timeExploration, timeZone: timeZone,
                            slotPlace: slot.resolvedPlace(home: memory.main))
        case .slots:
            SlotsSettings(displayedID: slot.id, placeName: memory.main.label)
        case .app:
            AppSettings(memory: $memory)
        }
    }
}

#Preview {
    SettingsPanel(slot: ClockSlotList.initial().firstActive,
                  memory: .constant(PlaceMemory(main: PlaceStore.defaultPlace)),
                  exploration: .constant(nil),
                  timeExploration: .constant(nil),
                  timeZone: .current,
                  tab: .constant(.appearance))
        .environment(ClockSlotStore(defaults: UserDefaults(suiteName: "preview.SettingsPanel")!))
        .frame(width: 300)
        .padding()
        .background(Palette.pageBackground)
}
