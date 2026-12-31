//
//  ClockColumn.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 28.12.2026.
//

import SwiftUI
import SolarCore

/// Le cadran et tout ce qui l’entoure, de haut en bas : nom, cadran, heure, heure légale,
/// ligne de date (réglage « Date »), condition du ciel, bande du ciel, lieu, date explorée, boutons de retour.
///
/// Le cadran lui-même est fourni par l’appelant (`dial`). Les éléments affichés dépendent de `options`.
/// `compact` réduit la bande du ciel quand la hauteur manque.
struct ClockColumn<Dial: View>: View {
    let state: ClockState
    let strip: SkyStrip?
    let condition: SkyCondition?
    let legalTime: String?
    /// La même heure sans les secondes, pour VoiceOver (nil : on lit `legalTime`).
    let legalTimeSpoken: String?
    /// L’heure solaire vraie (« HH:mm »), sous un cadran légal ; nil sinon.
    let solarTime: String?
    let dateLine: String?
    let compact: Bool
    let options: DialDisplay
    let isExploring: Bool
    let isTimeFixed: Bool
    let titleSummary: SlotSummary
    let titleShown: Bool
    /// Vrai : la ligne d’identité complète ; faux : sa forme compacte.
    let titleDetailed: Bool
    let placeName: String
    /// Vrai si le slot a son propre lieu (il ne suit pas Home) : le nom du lieu porte alors une épingle.
    let placeIsFixed: Bool
    let onEndExploration: () -> Void
    /// Vrai si le lieu exploré n’est pas celui du slot : « Use for this slot » est alors proposé.
    let canUseForSlot: Bool
    let onUseForSlot: () -> Void
    let onEndTimeExploration: () -> Void
    let dial: Dial
    /// Le côté du cadran (le plus petit de sa largeur et de sa hauteur), mesuré : la bande du ciel s’en sert
    /// pour sa largeur. Zéro avant la première mesure.
    @State private var dialSide: CGFloat = 0

    // Tailles de départ des textes. Elles suivent le réglage « Larger Text » (iOS, iPadOS).
    // Sur Mac, SwiftUI n’a pas de Dynamic Type : elles restent fixes.
    /// Lecture de l’heure (option « Time readout ») : l’heure, et le nom de l’heure latine, qui passe en titre
    /// quand les deux sont affichés.
    @ScaledMetric(relativeTo: .largeTitle) private var readoutSize = 28
    @ScaledMetric(relativeTo: .title2) private var latinHourSize = 24
    /// Informations textuelles : heure légale, date, condition du ciel.
    @ScaledMetric(relativeTo: .subheadline) private var infoSize = 16
    /// Informations secondaires : date explorée, boutons de retour.
    @ScaledMetric(relativeTo: .footnote) private var labelSize = 14
    @ScaledMetric(relativeTo: .caption2) private var iconSize = 12

    init(state: ClockState, strip: SkyStrip?, condition: SkyCondition?, legalTime: String?,
         legalTimeSpoken: String?, solarTime: String?,
         dateLine: String?, compact: Bool, options: DialDisplay,
         isExploring: Bool, isTimeFixed: Bool,
         titleSummary: SlotSummary, titleShown: Bool, titleDetailed: Bool = true,
         placeName: String, placeIsFixed: Bool,
         onEndExploration: @escaping () -> Void, canUseForSlot: Bool, onUseForSlot: @escaping () -> Void,
         onEndTimeExploration: @escaping () -> Void,
         @ViewBuilder dial: () -> Dial) {
        self.state = state
        self.strip = strip
        self.condition = condition
        self.legalTime = legalTime
        self.legalTimeSpoken = legalTimeSpoken
        self.solarTime = solarTime
        self.dateLine = dateLine
        self.compact = compact
        self.options = options
        self.isExploring = isExploring
        self.isTimeFixed = isTimeFixed
        self.titleSummary = titleSummary
        self.titleShown = titleShown
        self.titleDetailed = titleDetailed
        self.placeName = placeName
        self.placeIsFixed = placeIsFixed
        self.onEndExploration = onEndExploration
        self.canUseForSlot = canUseForSlot
        self.onUseForSlot = onUseForSlot
        self.onEndTimeExploration = onEndTimeExploration
        self.dial = dial()
    }

    /// Les boutons de sortie d’exploration : retour au lieu du slot, garder le lieu exploré pour ce slot, retour à
    /// maintenant.
    @ViewBuilder
    private var returnButtons: some View {
        if isExploring {
            Button(action: onEndExploration) {
                Label("Back to slot place", systemImage: "arrow.uturn.backward")
            }
            if canUseForSlot {
                Button(action: onUseForSlot) {
                    Label("Use for this slot", systemImage: "pin")
                }
            }
        }
        if isTimeFixed {
            Button(action: onEndTimeExploration) {
                Label("Back to now", systemImage: "clock.arrow.circlepath")
            }
        }
    }

    private var showReadout: Bool { options.contains(.readout) }
    private var showLegalTime: Bool { options.contains(.legalTime) }
    private var showCondition: Bool { options.contains(.condition) }
    private var showPlace: Bool { options.contains(.place) }
    private var showSkyStrip: Bool { options.contains(.skyStrip) }
    private var showLatinName: Bool { !options.contains(.latinNameHidden) }

    var body: some View {
        VStack(spacing: 8) {
            TitleLabel(summary: titleSummary, isShown: titleShown, isDetailed: titleDetailed)
            dial
                .onGeometryChange(for: CGFloat.self) { min($0.size.width, $0.size.height) } action: { dialSide = $0 }
            let latinName: String? = state.effectiveStyle != .solar ? state.latinHour?.fullName : nil
            let nameShown = showLatinName && latinName != nil
            if showReadout || nameShown {
                VStack(spacing: 2) {
                    if nameShown, let latinName {
                        Text(latinName)
                            .font(.system(size: latinHourSize, design: .serif))
                            .italic()
                            .foregroundStyle(Palette.gold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    if showReadout {
                        Text(state.readoutText(withSeconds: options.contains(.readoutSeconds)))
                            .font(.system(size: nameShown ? infoSize : readoutSize, weight: .light))
                            .monospacedDigit()
                            .foregroundStyle(nameShown ? Palette.textMid : Palette.gold)
                    }
                }
                .transition(.opacity)
            }
            if let legalTime, !(isExploring || isTimeFixed) {
                // Heure légale en texte : l’icône dit de quelle heure il s’agit. Un seul élément VoiceOver.
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: iconSize))
                        .accessibilityHidden(true)
                    Text(verbatim: legalTime)
                        .font(.system(size: infoSize))
                        .monospacedDigit()
                    // Contrepoids invisible, de la taille de l’icône : le texte reste centré sur l’axe du cadran.
                    Image(systemName: "clock")
                        .font(.system(size: iconSize))
                        .hidden()
                }
                .foregroundStyle(Palette.textMid)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .help("Legal time")
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Legal time")
                .accessibilityValue(legalTimeSpoken ?? legalTime)
                .accessibilityAddTraits(.updatesFrequently)
                .transition(.opacity)
            }
            if let solarTime {
                // Heure solaire vraie sous un cadran légal : un soleil, puis l’heure (contrepoids invisible).
                HStack(spacing: 4) {
                    Image(systemName: "sun.max")
                        .font(.system(size: iconSize))
                        .accessibilityHidden(true)
                    Text(verbatim: solarTime)
                        .font(.system(size: infoSize))
                        .monospacedDigit()
                    Image(systemName: "sun.max")
                        .font(.system(size: iconSize))
                        .hidden()
                }
                .foregroundStyle(Palette.textMid)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .help("True solar time")
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("True solar time")
                .accessibilityValue(solarTime)
                .transition(.opacity)
            }
            if let dateLine {
                Text(verbatim: dateLine)
                    .font(.system(size: infoSize))
                    .foregroundStyle(Palette.textMid)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .transition(.opacity)
            }
            if showCondition, let condition {
                Text(String(localized: condition.title))
                    .font(.system(size: infoSize))
                    .foregroundStyle(Palette.textMid)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .transition(.opacity)
            }
            if showSkyStrip, let strip {
                SkyStripView(strip: strip, showLatinMarks: state.effectiveStyle != .solar,
                             maxWidth: max(dialSide, compact ? 300 : 560),
                             scaleLimit: compact ? 300 : 560)
                    .padding(.top, compact ? 0 : 4)
                    .transition(.opacity)
            }
            if showPlace || isExploring {
                PlaceLabel(label: placeName, isExploring: isExploring, isFixed: placeIsFixed)
                    .transition(.opacity)
            }
            // En exploration : date et heure légale, juste sous le lieu.
            if let legalTime, isExploring || isTimeFixed {
                HStack(spacing: 4) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: iconSize))
                        .accessibilityHidden(true)
                    Text(verbatim: legalTime)
                        .monospacedDigit()
                }
                .font(.system(size: labelSize))
                .foregroundStyle(Palette.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .transition(.opacity)
            }
            if isExploring || isTimeFixed {
                // Côte à côte, ou l’un sous l’autre quand la largeur manque (jusqu’à trois boutons).
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { returnButtons }
                    VStack(spacing: 8) { returnButtons }
                }
                .font(.system(size: labelSize))
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(Palette.gold)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Le texte grandit avec le réglage de l’utilisateur, mais pas au point d’écraser le cadran.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        // Apparition et disparition en fondu quand un élément est activé ou désactivé.
        .animation(.easeInOut(duration: 0.3), value: showReadout)
        .animation(.easeInOut(duration: 0.3), value: showCondition)
        .animation(.easeInOut(duration: 0.3), value: showSkyStrip)
        .animation(.easeInOut(duration: 0.3), value: showPlace)
        .animation(.easeInOut(duration: 0.3), value: isExploring)
        .animation(.easeInOut(duration: 0.3), value: isTimeFixed)
        .animation(.easeInOut(duration: 0.3), value: showLegalTime)
        .animation(.easeInOut(duration: 0.3), value: solarTime != nil)
        .animation(.easeInOut(duration: 0.3), value: condition != nil)
        .animation(.easeInOut(duration: 0.3), value: showLatinName)
        .animation(.easeInOut(duration: 0.3), value: dateLine != nil)
    }
}
