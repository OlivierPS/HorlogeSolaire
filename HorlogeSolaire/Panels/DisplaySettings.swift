//
//  DisplaySettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Affichages complémentaires optionnels, propres au slot affiché (section « Information » de l’onglet Look).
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

    private var timeType: TimeType { slot.timeType }

    /// La ligne de date sous le cadran : « Off » ou l’un des formats, chacun montrant la date du jour.
    /// Les fenêtres du cadran ont leurs propres réglages (section Dial de Look).
    private var dateLineRow: some View {
        let picker = Picker("Date", selection: $options.dateLine) {
            Text("Off").tag(DateLineFormat.off)
            ForEach(DateLineFormat.formats, id: \.self) { format in
                Text(verbatim: DateLine.text(format: format, date: .now, timeZone: .current) ?? "")
                    .tag(format)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .fixedSize()

        return ViewThatFits(in: .horizontal) {
            HStack {
                Text("Date").fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 8)
                picker
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Date")
                picker
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Slot title", isOn: $options.flag(.description))
            if timeType.isLatin {
                // Cadran latin : l’ordre de la colonne de l’horloge.
                Toggle("Latin hour name", isOn: $options.absent(.latinNameHidden))
                Toggle("Time readout", isOn: $options.flag(.readout))
                Toggle("Legal time", isOn: $options.flag(.legalTime))
                Toggle("Seconds", isOn: $options.flag(.legalTimeSeconds))
                    .disabled(!options.contains(.legalTime))
                    .padding(.leading, 12)
            } else {
                // Autres cadrans : la date est dans le cadran (section Dial de Look, `DialDateSettings`),
                // la trotteuse aussi (`SecondHandSettings`).
                Toggle("Time readout", isOn: $options.flag(.readout))
                if timeType == .legal {
                    // Seule l’heure légale a des secondes exactes : aucun réglage équivalent pour les heures solaires.
                    Toggle("Seconds", isOn: $options.flag(.readoutSeconds))
                        .disabled(!options.contains(.readout))
                        .padding(.leading, 12)
                    Toggle("True solar time", isOn: $options.flag(.solarTime))
                }
                if timeType != .legal {
                    Toggle("Legal time", isOn: $options.flag(.legalTime))
                    Toggle("Seconds", isOn: $options.flag(.legalTimeSeconds))
                        .disabled(!options.contains(.legalTime))
                        .padding(.leading, 12)
                }
            }
            dateLineRow
            Toggle("Sky condition", isOn: $options.flag(.condition))
            Toggle("24-hour sky strip", isOn: $options.flag(.skyStrip))
            Toggle("Place", isOn: $options.flag(.place))
        }
        .toggleStyle(.trailingSwitch)
        .tint(Palette.gold)
    }
}

/// Date et jour de la semaine dans la fenêtre du cadran : réglages de la section « Dial » de Look.
/// Absents pour le cadran latin, dont le dessin n’a pas encore de fenêtre de date.
struct DialDateSettings: View {
    let slot: ClockSlot
    /// Faux pour un design dont le jour suit la date (`DialCapabilities.weekdayFollowsDate`) : pas de réglage « Weekday ».
    var offersWeekday = true

    var body: some View {
        DialDateEditor(slot: slot, offersWeekday: offersWeekday)
            .id("dialDate.\(slot.id)")
    }
}

private struct DialDateEditor: View {
    @AppStorage private var options: DialDisplay
    let offersWeekday: Bool

    init(slot: ClockSlot, offersWeekday: Bool) {
        self.offersWeekday = offersWeekday
        _options = AppStorage(wrappedValue: .stored(for: slot), DialDisplay.key(for: slot))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Date", isOn: $options.dateShown)
            if offersWeekday {
                Toggle("Weekday", isOn: $options.flag(.weekday))
                    .disabled(options.contains(.dateHidden))
                    .padding(.leading, 12)
            }
        }
    }
}

/// La trotteuse de l’heure légale : réglage de la section « Dial » de Look, sous le style des aiguilles.
struct SecondHandSettings: View {
    let slot: ClockSlot
    /// Le design sait montrer les secondes en chiffres : le réglage est alors un menu (Off, Numeric, Hand), sinon un interrupteur.
    var offersNumeric = false

    var body: some View {
        SecondHandEditor(slot: slot, offersNumeric: offersNumeric)
            .id("secondHand.\(slot.id)")
    }
}

private struct SecondHandEditor: View {
    @AppStorage private var options: DialDisplay
    let offersNumeric: Bool

    init(slot: ClockSlot, offersNumeric: Bool) {
        self.offersNumeric = offersNumeric
        _options = AppStorage(wrappedValue: .stored(for: slot), DialDisplay.key(for: slot))
    }

    var body: some View {
        if offersNumeric {
            secondsRow
        } else {
            Toggle("Second hand", isOn: $options.flag(.secondHand))
        }
    }

    /// « Seconds » : Off, Numeric (des chiffres, à la place du jour de la semaine) ou Hand (la trotteuse).
    private var secondsRow: some View {
        let picker = Picker("Seconds", selection: $options.secondsMode) {
            Text("Off").tag(DialDisplay.SecondsMode.off)
            Text("Numeric").tag(DialDisplay.SecondsMode.numeric)
            Text("Hand").tag(DialDisplay.SecondsMode.hand)
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .fixedSize()

        return ViewThatFits(in: .horizontal) {
            HStack {
                Text("Seconds").fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 8)
                picker
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Seconds")
                picker
            }
        }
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
