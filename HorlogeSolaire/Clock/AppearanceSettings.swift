//
//  AppearanceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2025.
//


import SwiftUI
import SolarCore

/// Apparence : aiguilles, indicateur jour/nuit, anneau et ciel. Propre au cadran affiché,
/// sauf « Night begins at » et « Black background », qui valent pour toute l’app.
struct AppearanceSettings: View {
    @AppStorage(PrefKey.dial) private var dialRawValue = ""

    var body: some View {
        let dial = DialKind(rawValue: dialRawValue) ?? .trueSolar
        LookEditor(dial: dial)
            .id(dial.settingsGroup)
    }
}

private struct LookEditor: View {
    let dial: DialKind
    @AppStorage private var handStyle: HandStyle
    @AppStorage private var dialBackground: DialBackground
    @AppStorage private var dayNight: DayNightStyle
    @AppStorage private var ringMode: RingMode
    @AppStorage private var showGoldenHour: Bool
    @AppStorage private var cycleHours: CycleHours
    @AppStorage private var zeroPosition: ZeroPosition
    @AppStorage(PrefKey.night) private var night: NightSetting = .civil
    @AppStorage(PrefKey.blackBackground) private var blackBackground = false
    @AppStorage private var twoHands: Bool
    @AppStorage(DisplayKey.keepAwake) private var keepAwake = false

    init(dial: DialKind) {
        self.dial = dial
        let look = DialLook.stored(for: dial)
        _handStyle = AppStorage(wrappedValue: look.handStyle, DialLook.key(PrefKey.handStyle, for: dial))
        _dialBackground = AppStorage(wrappedValue: look.dialBackground,
                                     DialLook.key(PrefKey.dialBackground, for: dial))
        _dayNight = AppStorage(wrappedValue: look.dayNight, DialLook.key(PrefKey.dayNight, for: dial))
        _ringMode = AppStorage(wrappedValue: look.ringMode, DialLook.key(PrefKey.ringMode, for: dial))
        _showGoldenHour = AppStorage(wrappedValue: look.showGoldenHour,
                                     DialLook.key(PrefKey.showGoldenHour, for: dial))
        _cycleHours = AppStorage(wrappedValue: look.cycleHours, DialLook.key(PrefKey.cycleHours, for: dial))
        _zeroPosition = AppStorage(wrappedValue: look.zeroPosition,
                                   DialLook.key(PrefKey.zeroPosition, for: dial))
        _twoHands = AppStorage(wrappedValue: look.twoHands, DialLook.key(PrefKey.twoHands, for: dial))
    }

    /// Choix du zéro. « Switching » (en bas de jour, en haut de nuit) n’existe que pour le latin.
    private var zeroChoices: [ZeroPosition] {
        dial == .latin ? [.top, .bottom, .switching] : [.top, .bottom]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                Text("Dial:")
                    .foregroundStyle(Palette.textDim)
                Text(dial.lookTitle)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.textMid)
            }
            .font(.footnote)
            .lineLimit(1)
            .padding(.top, 4)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            pickerRow("Hours", selection: $cycleHours, options: CycleHours.allCases) { $0.title }
            if dial.allowsZeroPositionChoice(cycleHours: cycleHours) {
                pickerRow("Zero position", selection: $zeroPosition,
                          options: zeroChoices) { $0.title }
            }
            if dial.allowsTwoHandsChoice(cycleHours: cycleHours) {
                pickerRow("Number of hands", selection: $twoHands, options: [false, true]) {
                    $0 ? "Two" : "One"
                }
            }
            pickerRow("Hands style", selection: $handStyle, options: HandStyle.allCases) { $0.title }
            pickerRow("Dial background", selection: $dialBackground,
                      options: DialBackground.allCases) { $0.title }
            pickerRow("Day/night indicator", selection: $dayNight,
                      options: [.off, .symbol, .background]) { $0.title }
            pickerRow("Twilight ring", selection: $ringMode,
                      options: [.off, .near, .always]) { $0.title }
            Toggle("Golden hour on dial", isOn: $showGoldenHour)
                .toggleStyle(.switch)
                .tint(Palette.gold)
            Divider()
                .overlay(Palette.rule)
            SettingsSectionTitle("Whole app")
            pickerRow("Night begins at", selection: $night, options: NightSetting.allCases) { $0.title }
            Toggle("Black background", isOn: $blackBackground)
                .toggleStyle(.switch)
                .tint(Palette.gold)
            ActiveDialsList()
            Toggle("Keep screen on", isOn: $keepAwake)
                .toggleStyle(.switch)
                .tint(Palette.gold)
            #if os(iOS)
            AboutRow()
            #endif
        }
    }

    private func pickerRow<Value: Hashable>(
        _ label: LocalizedStringKey, selection: Binding<Value>, options: [Value],
        title: @escaping (Value) -> LocalizedStringKey
    ) -> some View {
        let picker = Picker(label, selection: selection) {
            ForEach(options, id: \.self) { Text(title($0)).tag($0) }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .fixedSize()

        return ViewThatFits(in: .horizontal) {
            HStack {
                Text(label).fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 8)
                picker
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                picker
            }
        }
    }
}

private extension CycleHours {
    var title: LocalizedStringKey {
        switch self {
        case .twelve: "12 hours"
        case .twentyFour: "24 hours"
        }
    }
}

private extension ZeroPosition {
    var title: LocalizedStringKey {
        switch self {
        case .top: "Top"
        case .right: "Right"
        case .bottom: "Bottom"
        case .left: "Left"
        case .switching: "Switching"
        }
    }
}

private extension HandStyle {
    var title: LocalizedStringKey {
        switch self {
        case .dauphine: "Dauphine"
        case .breguet: "Breguet"
        }
    }
}

private extension DialBackground {
    var title: LocalizedStringKey {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

private extension DayNightStyle {
    var title: LocalizedStringKey {
        switch self {
        case .symbol: "Symbol"
        case .background: "Background"
        case .off: "Off"
        }
    }
}

private extension RingMode {
    var title: LocalizedStringKey {
        switch self {
        case .near: "Near twilight"
        case .always: "Always"
        case .off: "Off"
        }
    }
}

private extension NightSetting {
    var title: LocalizedStringKey {
        switch self {
        case .civil: "Civil (−6°)"
        case .nautical: "Nautical (−12°)"
        case .astro: "Astronomical (−18°)"
        }
    }
}

private extension DialKind {
    /// Nom du cadran (ou du groupe de cadrans) auquel s’appliquent les réglages affichés.
    var lookTitle: LocalizedStringKey {
        switch self {
        case .trueSolar: "True solar time"
        case .meanSolar: "Mean solar time"
        case .latin: "Latin hours"
        case .legal: "Legal time"
        }
    }
}


#Preview {
    AppearanceSettings()
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
