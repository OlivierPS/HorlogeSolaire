//
//  AppearanceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


import SwiftUI
import SolarCore

/// Apparence : aiguilles, indicateur jour/nuit, anneau et ciel.
struct AppearanceSettings: View {
    @AppStorage(PrefKey.handStyle) private var handStyle: HandStyle = .dauphine
    @AppStorage(PrefKey.dayNight) private var dayNight: DayNightStyle = PrefDefault.dayNight
    @AppStorage(PrefKey.ringMode) private var ringMode: RingMode = .near
    @AppStorage(PrefKey.night) private var night: NightSetting = .civil
    @AppStorage(PrefKey.showGoldenHour) private var showGoldenHour = true
    @AppStorage(PrefKey.dialBackground) private var dialBackground: DialBackground = PrefDefault.dialBackground
    @AppStorage(PrefKey.blackBackground) private var blackBackground = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            pickerRow("Hands", selection: $handStyle, options: HandStyle.allCases) { $0.title }
            pickerRow("Dial background", selection: $dialBackground,
                      options: DialBackground.allCases) { $0.title }
            pickerRow("Day/night indicator", selection: $dayNight,
                      options: [.off, .symbol, .background]) { $0.title }
            pickerRow("Twilight ring", selection: $ringMode,
                      options: [.off, .near, .always]) { $0.title }
            pickerRow("Night begins at", selection: $night, options: NightSetting.allCases) { $0.title }
            Toggle("Golden hour on dial", isOn: $showGoldenHour)
                .toggleStyle(.switch)
                .tint(Palette.gold)
            Toggle("Black background", isOn: $blackBackground)
                .toggleStyle(.switch)
                .tint(Palette.gold)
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

#Preview {
    AppearanceSettings()
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
