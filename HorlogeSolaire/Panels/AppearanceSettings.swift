//
//  AppearanceSettings.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2025.
//


import SwiftUI
import SolarCore

/// Apparence et informations affichées, propres au slot affiché : type d’heure, aiguilles, indicateur
/// jour/nuit, anneau du ciel, éléments autour du cadran. Les réglages de toute l’app sont dans `AppSettings`.
/// Le type d’heure est une ligne en tête ; le reste est en quatre sections ouvrables, dont une seule est
/// ouverte à la fois (l’état est mémorisé par fenêtre) ; fermée, une section rappelle sa valeur.
struct AppearanceSettings: View {
    let slot: ClockSlot

    var body: some View {
        LookEditor(slot: slot)
            .id("look.\(slot.id)")
    }
}

private struct LookEditor: View {
    let slot: ClockSlot
    @Environment(ClockSlotStore.self) private var store
    @AppStorage private var dayNight: DayNightStyle
    @AppStorage private var nightStart: NightStart
    @AppStorage private var ringVisibility: RingVisibility
    @AppStorage private var ringTransitionDuration: RingTransitionDuration
    @AppStorage private var showGoldenHour: Bool
    @AppStorage private var ringUpTo: TwilightLimit
    /// Le tour de cadran que l’utilisateur a choisi ; `cycleHours` est celui que le slot montre.
    @AppStorage private var storedCycleHours: CycleHours
    @AppStorage private var zeroPosition: ZeroPosition
    @AppStorage private var twoHands: Bool

    /// Les sections ouvrables de Look : une seule est ouverte à la fois (accordéon).
    private enum LookSection: String {
        case dial, dayNight, skyRing, information
    }

    /// La section ouverte (chaîne vide : aucune), mémorisée par fenêtre. Au départ : Dial.
    @SceneStorage("panel.look.open") private var openSection = LookSection.dial.rawValue
    @Environment(\.panelScroll) private var panelScroll

    init(slot: ClockSlot) {
        self.slot = slot
        let look = DialLook.stored(for: slot)
        _dayNight = AppStorage(wrappedValue: look.dayNight, DialLook.key(PrefKey.dayNight, for: slot))
        _nightStart = AppStorage(wrappedValue: look.nightStart,
                                 DialLook.key(PrefKey.nightStartsAt, for: slot))
        _ringVisibility = AppStorage(wrappedValue: look.ring.visibility,
                                     DialLook.key(PrefKey.ringVisibility, for: slot))
        _ringTransitionDuration = AppStorage(wrappedValue: look.ring.transitionDuration,
                                             DialLook.key(PrefKey.ringTransitionDuration, for: slot))
        _showGoldenHour = AppStorage(wrappedValue: look.ring.showsGoldenHour,
                                     DialLook.key(PrefKey.ringGolden, for: slot))
        _ringUpTo = AppStorage(wrappedValue: look.ring.upTo, DialLook.key(PrefKey.ringUpTo, for: slot))
        _storedCycleHours = AppStorage(wrappedValue: .twelve, DialLook.key(PrefKey.cycleHours, for: slot))
        _zeroPosition = AppStorage(wrappedValue: look.zeroPosition,
                                   DialLook.key(PrefKey.zeroPosition, for: slot))
        _twoHands = AppStorage(wrappedValue: look.twoHands, DialLook.key(PrefKey.twoHands, for: slot))
    }

    private var timeType: TimeType { slot.timeType }

    /// Ce que montre le slot d’après ses choix enregistrés (`DialDesignCatalog.resolve`) : le design et le tour de cadran.
    private var resolution: DialResolution {
        DialDesignCatalog.resolve(designID: slot.designID, timeType: timeType, cycleHours: storedCycleHours)
    }

    /// Le tour de cadran que montre le slot.
    private var cycleHours: CycleHours { resolution.cycleHours }

    /// Choix du zéro. « Switching » (en bas de jour, en haut de nuit) n’existe que pour le latin.
    private var zeroChoices: [ZeroPosition] {
        timeType.zeroChoices(cycleHours: cycleHours)
    }

    /// La position du zéro que le sélecteur affiche. La valeur enregistrée n’est écrite que si l’utilisateur
    /// touche le sélecteur : « switching » reste enregistré sur un solaire de 24 h, où il est ignoré.
    private var shownZeroPosition: Binding<ZeroPosition> {
        Binding(get: { timeType.shownZeroPosition(stored: zeroPosition, cycleHours: cycleHours) },
                set: { zeroPosition = $0 })
    }

    /// Le design que montre le slot (voir `resolution`).
    private var design: any DialDesign { DialDesignCatalog.design(id: resolution.designID) }

    /// Les jeux d’aiguilles du design du slot.
    private var handChoices: [String] { design.handSets.map { $0.id } }

    /// Le jeu que montre le sélecteur : celui du slot, ou le jeu par défaut du design s’il n’en a pas ou s’il est inconnu.
    private var handsSelection: Binding<String> {
        Binding(get: { design.resolvedHandsID(slot.handsID) },
                set: { store.setHands($0, id: slot.id) })
    }

    /// Le design du slot a une variante nuit : sans elle, l’indicateur « Background » n’a aucun effet.
    private var hasNightVariant: Bool {
        design.capabilities.hasNightVariant
    }

    /// Les designs qui savent afficher le type d’heure du slot, dans l’ordre du catalogue. Le tour de cadran ne limite pas
    /// le choix : le slot passe au tour que le design dessine, et retrouve le sien avec un design qui le dessine.
    private var designChoices: [String] {
        DialDesignCatalog.designs.filter { $0.capabilities.timeTypes.contains(timeType) }.map { $0.id }
    }

    /// Le design que montre le sélecteur : celui que montre le slot.
    private var designSelection: Binding<String> {
        Binding(get: { resolution.designID },
                set: { store.setDesign($0, id: slot.id) })
    }

    /// « Night starts at » n’a de sens que si l’indicateur est affiché et si la nuit est un choix
    /// (pas sur le cadran latin, dont la nuit est celle du Soleil couché).
    private var showsNightStart: Bool {
        dayNight != .off && timeType.allowsNightStartChoice
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                Text("Slot:")
                    .foregroundStyle(Palette.textDim)
                Text(slot.displayTitle)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.textMid)
            }
            .font(.footnote)
            .lineLimit(1)
            .padding(.top, 4)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            timeTypeRow

            Divider()
                .overlay(Palette.rule)
            DisclosureGroup(isExpanded: isOpen(.dial)) {
                dialSection
            } label: {
                PanelSectionLabel("Dial") { Text(design.title) }.id(LookSection.dial)
            }

            Divider()
                .overlay(Palette.rule)
            DisclosureGroup(isExpanded: isOpen(.dayNight)) {
                dayNightSection
            } label: {
                PanelSectionLabel("Day and night") { Text(dayNight.title) }.id(LookSection.dayNight)
            }

            Divider()
                .overlay(Palette.rule)
            DisclosureGroup(isExpanded: isOpen(.skyRing)) {
                skyRingSection
            } label: {
                PanelSectionLabel("Sky ring") { Text(ringVisibility.title) }.id(LookSection.skyRing)
            }

            Divider()
                .overlay(Palette.rule)
            DisclosureGroup(isExpanded: isOpen(.information)) {
                DisplaySettings(slot: slot)
            } label: {
                PanelSectionLabel("Additional information").id(LookSection.information)
            }
        }
        .disclosureGroupStyle(PanelDisclosureStyle())
        .toggleStyle(.trailingSwitch)
        .tint(Palette.gold)
        .animation(.easeInOut(duration: 0.2), value: dayNight)
        .animation(.easeInOut(duration: 0.2), value: ringVisibility)
        .animation(.easeInOut(duration: 0.2), value: cycleHours)
        .animation(.easeInOut(duration: 0.2), value: timeType)
        .onChange(of: openSection) { _, section in
            guard let target = LookSection(rawValue: section) else { return }
            // Après l’animation d’ouverture et de fermeture (0,2 s) : la mise en page est alors stable.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                guard openSection == section else { return }
                panelScroll(target)
            }
        }
    }

    /// L’état d’une section ouvrable. Ouvrir une section referme celle qui était ouverte ;
    /// toucher la section ouverte la referme, et toutes les sections peuvent être fermées.
    private func isOpen(_ section: LookSection) -> Binding<Bool> {
        Binding(
            get: { openSection == section.rawValue },
            set: { openSection = $0 ? section.rawValue : "" })
    }

    /// Le type d’heure du slot affiché. Changer de type ne réinitialise rien : les réglages restent sous
    /// les clés du slot, ceux qui n’ont pas de sens pour le nouveau type sont ignorés, et revenir au type
    /// précédent retrouve tout (`ClockSlotStore.setTimeType`).
    private var timeTypeRow: some View {
        pickerRowCore("Time type",
                      selection: Binding(get: { slot.timeType },
                                         set: { store.setTimeType($0, id: slot.id) }),
                      options: TimeType.allCases) { Text(String(localized: $0.defaultTitle)) }
    }

    /// Sous « Design » : le design enregistré ne sait pas afficher le type d’heure, un autre le remplace à l’écran.
    @ViewBuilder
    private var designNote: some View {
        let wanted = DialDesignCatalog.design(id: slot.designID)
        if resolution.designID != wanted.id {
            let shown = String(localized: design.title)
            let stored = String(localized: wanted.title)
            footnote("Showing \(shown) because \(stored) can’t show this time type.")
        }
    }

    /// Sous « Hours » : le design ne dessine pas le tour choisi ; le choix reste enregistré.
    @ViewBuilder
    private var cycleNote: some View {
        if cycleHours != storedCycleHours {
            let name = String(localized: design.title)
            footnote("\(name) can’t show \(storedCycleHours.titleText). Your choice is kept.")
        }
    }

    private func footnote(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Palette.textDim)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var dialSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            pickerRowCore("Design", selection: designSelection, options: designChoices,
                          text: { Text(DialDesignCatalog.design(id: $0).title) })
            designNote
            if handChoices.count > 1 {
                pickerRowCore("Hands style", selection: handsSelection, options: handChoices) { id in
                    design.handSets.first { $0.id == id }.map { Text($0.title) } ?? Text(verbatim: id)
                }
            }
            pickerRow("Hours", selection: Binding(get: { cycleHours }, set: { storedCycleHours = $0 }),
                      options: CycleHours.allCases) { $0.title } isEnabled: {
                design.capabilities.supports(timeType, cycleHours: $0)
            }
            cycleNote
            if timeType.allowsZeroPositionChoice(cycleHours: cycleHours) {
                pickerRow("Zero position", selection: shownZeroPosition,
                          options: zeroChoices) { $0.title }
            }
            if timeType.allowsTwoHandsChoice(cycleHours: cycleHours) {
                pickerRow("Number of hands", selection: $twoHands, options: [false, true]) {
                    $0 ? "Two" : "One"
                }
            }
            if timeType == .legal && design.capabilities.hasSecondHand {
                SecondHandSettings(slot: slot, offersNumeric: design.capabilities.hasNumericSeconds)
            }
            if !timeType.isLatin && design.capabilities.hasDateWindows {
                DialDateSettings(slot: slot, offersWeekday: !design.capabilities.weekdayFollowsDate)
            }
        }
    }

    private var dayNightSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            pickerRow("Day/night indicator", selection: $dayNight,
                      options: [.off, .symbol, .background]) { $0.title } isEnabled: {
                $0 != .background || hasNightVariant
            }
            if dayNight == .background && !hasNightVariant {
                Text("This design has no night dial.")
                    .font(.footnote)
                    .foregroundStyle(Palette.textDim)
            }
            if showsNightStart {
                pickerRow("Night starts at", selection: $nightStart,
                          options: NightStart.allCases) { $0.title }
                    .padding(.leading, 12)
            }
        }
    }

    private var skyRingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            pickerRow("Show ring", selection: $ringVisibility,
                      options: RingVisibility.allCases) { $0.title }
            if ringVisibility == .nearTwilight {
                pickerRow("Transition duration", selection: $ringTransitionDuration,
                          options: RingTransitionDuration.allCases) { $0.title }
                    .padding(.leading, 12)
            }
            pickerRow("Up to", selection: $ringUpTo, options: TwilightLimit.allCases) { $0.title }
            Toggle("ring.golden.hours", isOn: $showGoldenHour)
        }
    }

    /// Une ligne « libellé et menu » dont les choix sont des clés de localisation.
    private func pickerRow<Value: Hashable>(
        _ label: LocalizedStringKey, selection: Binding<Value>, options: [Value],
        title: @escaping (Value) -> LocalizedStringKey,
        isEnabled: @escaping (Value) -> Bool = { _ in true }
    ) -> some View {
        pickerRowCore(label, selection: selection, options: options,
                      text: { Text(title($0)) }, isEnabled: isEnabled)
    }

    /// Une ligne « libellé et menu » dont les choix sont des textes déjà prêts (par exemple un nom localisé
    /// obtenu d’un `LocalizedStringResource`). Le libellé passe à la ligne si la largeur manque.
    /// Un choix que `isEnabled` refuse reste visible, estompé, et ne peut pas être choisi.
    private func pickerRowCore<Value: Hashable>(
        _ label: LocalizedStringKey, selection: Binding<Value>, options: [Value],
        text: @escaping (Value) -> Text,
        isEnabled: @escaping (Value) -> Bool = { _ in true }
    ) -> some View {
        let picker = Picker(label, selection: selection) {
            ForEach(options, id: \.self) { text($0).tag($0).selectionDisabled(!isEnabled($0)) }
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
    /// Le même texte, en `String` (pour une phrase qui l’insère).
    var titleText: String {
        switch self {
        case .twelve: String(localized: "12 hours")
        case .twentyFour: String(localized: "24 hours")
        }
    }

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

private extension DayNightStyle {
    var title: LocalizedStringKey {
        switch self {
        case .symbol: "Symbol"
        case .background: "Night dial"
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


#Preview {
    AppearanceSettings(slot: ClockSlotList.initial().firstActive)
        .environment(ClockSlotStore(defaults: UserDefaults(suiteName: "preview.AppearanceSettings")!))
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
