//
//  SettingsPanel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

enum SettingsTab: String, CaseIterable {
    case appearance
    case display
    case place
    case time

    var title: LocalizedStringKey {
        switch self {
        case .appearance: "Look"
        case .display: "Display"
        case .place: "Place"
        case .time: "Time"
        }
    }
}

extension SettingsTab {
    /// Hauteur dont les panneaux ont besoin pour que Details accompagne Settings en exploration :
    /// Details (environ 340 pt) plus la hauteur utile de l’onglet. Un onglet plus long défile.
    var panelsNeededHeight: CGFloat {
        switch self {
        case .time: 660
        case .display: 760
        case .appearance: 1040
        case .place: 980
        }
    }
}


/// Réglages, répartis en onglets.
struct SettingsPanel: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Le slot affiché dans cette fenêtre : c’est lui que les onglets Look et Display modifient.
    let slot: ClockSlot
    @Binding var memory: PlaceMemory
    @Binding var exploration: PlaceRecord?
    @Binding var timeExploration: TimeExploration?
    let timeZone: TimeZone
    @Binding var tab: SettingsTab

    /// Largeur de la marge du panneau où se place l’ascenseur quand le contenu défile.
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            tabSelector
            ViewThatFits(in: .vertical) {
                tabContent
                tabContent.panelScrolling()
            }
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
        case .appearance: AppearanceSettings(slot: slot)
        case .place: PlaceSettings(memory: $memory, exploration: $exploration)
        case .time: TimeSettings(timeExploration: $timeExploration, timeZone: timeZone)
        case .display: DisplaySettings(slot: slot)
        }
    }
}

/// Affichages complémentaires optionnels, propres au slot affiché.
struct DisplaySettings: View {
    let slot: ClockSlot

    var body: some View {
        DialDisplayEditor(slot: slot)
            .id("display.\(slot.id)")
    }
}

private struct DialDisplayEditor: View {
    let slot: ClockSlot
    @AppStorage private var options: DialDisplay

    init(slot: ClockSlot) {
        self.slot = slot
        _options = AppStorage(wrappedValue: .stored(for: slot), DialDisplay.key(for: slot))
    }

    private var dial: TimeType { slot.timeType }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Dial name", isOn: $options.flag(.description))
            if dial.isLatin {
                // Cadran latin : l’ordre de la colonne de l’horloge. La date se lit sous l’heure légale
                // et comprend toujours le jour de la semaine.
                Toggle("Latin hour name", isOn: $options.absent(.latinNameHidden))
                Toggle("Time readout", isOn: $options.flag(.readout))
                Toggle("Legal time", isOn: $options.flag(.legalTime))
                Toggle("Date", isOn: $options.dateShown)
            } else {
                // Autres cadrans : la date est dans le cadran.
                if dial == .legal {
                    Toggle("Second hand", isOn: $options.flag(.secondHand))
                }
                Toggle("Date", isOn: $options.dateShown)
                Toggle("Weekday", isOn: $options.flag(.weekday))
                    .disabled(options.contains(.dateHidden))
                    .padding(.leading, 12)
                Toggle("Time readout", isOn: $options.flag(.readout))
                if dial != .legal {
                    Toggle("Legal time", isOn: $options.flag(.legalTime))
                }
            }
            Toggle("Twilight & golden hour", isOn: $options.flag(.condition))
            Toggle("24-hour sky strip", isOn: $options.flag(.skyStrip))
            Toggle("Place", isOn: $options.flag(.place))
        }
        .toggleStyle(.trailingSwitch)
        .tint(Palette.gold)
    }
}

private extension Binding where Value == DialDisplay {
    /// Expose une option de l’`OptionSet` comme un Bool pour un `Toggle`.
    func flag(_ option: DialDisplay) -> Binding<Bool> {
        Binding<Bool>(
            get: { wrappedValue.contains(option) },
            set: { on in
                if on { wrappedValue.insert(option) } else { wrappedValue.remove(option) }
            })
    }
    /// Variante inversée de `flag` : vrai quand l’option est absente.
    func absent(_ option: DialDisplay) -> Binding<Bool> {
        Binding<Bool>(
            get: { !wrappedValue.contains(option) },
            set: { on in
                if on { wrappedValue.remove(option) } else { wrappedValue.insert(option) }
            })
    }
    /// Quantième affiché. Éteint, il éteint aussi le jour de la semaine, qui en dépend.
    var dateShown: Binding<Bool> {
        Binding<Bool>(
            get: { !wrappedValue.contains(.dateHidden) },
            set: { on in
                if on {
                    wrappedValue.remove(.dateHidden)
                } else {
                    wrappedValue.insert(.dateHidden)
                    wrappedValue.remove(.weekday)
                }
            })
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
