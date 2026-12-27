//
//  AppearanceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2025.
//


import SwiftUI
import SolarCore

/// Apparence : aiguilles, indicateur jour/nuit, anneau du ciel. Propre au cadran affiché,
/// sauf « Black background » et les réglages de l’app, qui valent pour toute l’app.
struct AppearanceSettings: View {
    @AppStorage(PrefKey.dial) private var dialRawValue = ""

    var body: some View {
        let dial = TimeType(rawValue: dialRawValue) ?? .trueSolar
        LookEditor(dial: dial)
            .id(dial.settingsGroup)
    }
}

private struct LookEditor: View {
    let dial: TimeType
    @AppStorage private var handStyle: HandStyle
    @AppStorage private var dialBackground: DialBackground
    @AppStorage private var dayNight: DayNightStyle
    @AppStorage private var nightStart: NightStart
    @AppStorage private var ringVisibility: RingVisibility
    @AppStorage private var ringTransitionDuration: RingTransitionDuration
    @AppStorage private var showGoldenHour: Bool
    @AppStorage private var ringUpTo: TwilightLimit
    @AppStorage private var cycleHours: CycleHours
    @AppStorage private var zeroPosition: ZeroPosition
    @AppStorage(PrefKey.blackBackground) private var blackBackground = false
    @AppStorage private var twoHands: Bool
    @AppStorage(DisplayKey.keepAwake) private var keepAwake = false

    init(dial: TimeType) {
        self.dial = dial
        let look = DialLook.stored(for: dial)
        _handStyle = AppStorage(wrappedValue: look.handStyle, DialLook.key(PrefKey.handStyle, for: dial))
        _dialBackground = AppStorage(wrappedValue: look.dialBackground,
                                     DialLook.key(PrefKey.dialBackground, for: dial))
        _dayNight = AppStorage(wrappedValue: look.dayNight, DialLook.key(PrefKey.dayNight, for: dial))
        _nightStart = AppStorage(wrappedValue: look.nightStart,
                                 DialLook.key(PrefKey.nightStartsAt, for: dial))
        _ringVisibility = AppStorage(wrappedValue: look.ring.visibility,
                                     DialLook.key(PrefKey.ringVisibility, for: dial))
        _ringTransitionDuration = AppStorage(wrappedValue: look.ring.transitionDuration, DialLook.key(PrefKey.ringTransitionDuration, for: dial))
        _showGoldenHour = AppStorage(wrappedValue: look.ring.showsGoldenHour,
                                     DialLook.key(PrefKey.ringGolden, for: dial))
        _ringUpTo = AppStorage(wrappedValue: look.ring.upTo, DialLook.key(PrefKey.ringUpTo, for: dial))
        _cycleHours = AppStorage(wrappedValue: look.cycleHours, DialLook.key(PrefKey.cycleHours, for: dial))
        _zeroPosition = AppStorage(wrappedValue: look.zeroPosition,
                                   DialLook.key(PrefKey.zeroPosition, for: dial))
        _twoHands = AppStorage(wrappedValue: look.twoHands, DialLook.key(PrefKey.twoHands, for: dial))
    }

    /// Choix du zéro. « Switching » (en bas de jour, en haut de nuit) n’existe que pour le latin.
    private var zeroChoices: [ZeroPosition] {
        dial == .latin ? [.top, .bottom, .switching] : [.top, .bottom]
    }

    /// « Night starts at » n’a de sens que si l’indicateur est affiché et si la nuit est un choix
    /// (pas sur le cadran latin, dont la nuit est celle du Soleil couché).
    private var showsNightStart: Bool {
        dayNight != .off && dial.allowsNightStartChoice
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

            Divider()
                .overlay(Palette.rule)
            SettingsSectionTitle("Day and night")
            pickerRow("Day/night indicator", selection: $dayNight,
                      options: [.off, .symbol, .background]) { $0.title }
            if showsNightStart {
                pickerRow("Night starts at", selection: $nightStart,
                          options: NightStart.allCases) { $0.title }
                    .padding(.leading, 12)
            }

            Divider()
                .overlay(Palette.rule)
            SettingsSectionTitle("Sky ring")
            pickerRow("Show ring", selection: $ringVisibility,
                      options: RingVisibility.allCases) { $0.title }
            if ringVisibility == .nearTwilight {
                pickerRow("Transition duration", selection: $ringTransitionDuration,
                          options: RingTransitionDuration.allCases) { $0.title }
                    .padding(.leading, 12)
            }
            pickerRow("Up to", selection: $ringUpTo, options: TwilightLimit.allCases) { $0.title }
            Toggle("Golden hour", isOn: $showGoldenHour)

            Divider()
                .overlay(Palette.rule)
            SettingsSectionTitle("Whole app")
            Toggle("Black background", isOn: $blackBackground)
            ActiveDialsList()
            Toggle("Keep screen on", isOn: $keepAwake)
            #if os(iOS)
            AboutRow()
            #endif
        }
        .toggleStyle(.trailingSwitch)
        .tint(Palette.gold)
        .animation(.easeInOut(duration: 0.2), value: dayNight)
        .animation(.easeInOut(duration: 0.2), value: ringVisibility)
        .animation(.easeInOut(duration: 0.2), value: cycleHours)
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

private extension NightStart {
    var title: LocalizedStringKey {
        switch self {
        case .sunriseSunset: "Sunset"
        case .civil: "End of civil twilight"
        case .nautical: "End of nautical twilight"
        case .astronomical: "End of astronomical twilight"
        }
    }
}

private extension RingVisibility {
    var title: LocalizedStringKey {
        switch self {
        case .never: "Never"
        case .nearTwilight: "Near twilight"
        case .always: "Always"
        }
    }
}

private extension RingTransitionDuration {
    var title: LocalizedStringKey {
        switch self {
        case .off: "ring.transition.none"          // RingTransitionDuration
        case .tenMinutes: "10 minutes"
        case .twentyMinutes: "20 minutes"
        case .thirtyMinutes: "30 minutes"
        case .sixtyMinutes: "1 hour"
        }
    }
}

private extension TwilightLimit {
    var title: LocalizedStringKey {
        switch self {
        case .noTwilight: "ring.upTo.none"   // TwilightLimit
        case .civil: "Civil (−6°)"
        case .nautical: "Nautical (−12°)"
        case .astronomical: "Astronomical (−18°)"
        }
    }
}

private extension TimeType {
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
