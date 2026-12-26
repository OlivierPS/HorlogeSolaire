import SwiftUI
import SolarCore
#if os(iOS)
import UIKit
#endif

/// Écran principal : l’horloge, ses informations annexes et les panneaux latéraux.
///
/// Organisation du fichier :
/// 1. État et réglages (ce qui change, ce qui est mémorisé).
/// 2. `body` : cycle de vie et réactions aux changements.
/// 3. `content(at:)` : calcul de l’état de l’horloge à un instant donné, puis mise en page.
/// 4. Colonne de l’horloge (`clockColumn`), cadran (`dialArea`) et panneaux.
/// 5. Gestes (tap, balayage) et navigation entre cadrans.
/// 6. Minuteries de l’interface (contrôles, nom du cadran).
///
/// Principe d’interaction : le cadran et le reste de l’écran sont deux zones distinctes.
/// - Tap sur le cadran : masque l’interface si elle est affichée, montre le nom du cadran.
/// - Balayage sur le cadran : change de cadran, et n’affiche que son nom.
/// - Tap en dehors du cadran : affiche toute l’interface (contrôles, barre d’état).
struct ClockScreen: View {

    // MARK: - Données (lieux et temps)

    /// Les trois mémoires de lieux, enregistrées. Main location = lieu de référence.
    @State private var memory = PlaceStore.load()
    /// Lieu exploré, temporaire (jamais enregistré). nil hors exploration.
    @State private var exploration: PlaceRecord?
    /// Date et heure fixées à la main, temporaires. nil = heure réelle.
    @State private var timeExploration: TimeExploration?

    private var isExploring: Bool { exploration != nil }
    private var isTimeFixed: Bool { timeExploration != nil }
    /// Lieu utilisé pour tous les calculs : le lieu exploré s’il y en a un, sinon le lieu de référence.
    private var activePlace: PlaceRecord { exploration ?? memory.main }

    // MARK: - Cadran affiché

    /// Cadran actuellement affiché. Mémorisé dans les préférences à chaque changement.
    @State private var dial: DialKind
    /// Côté d’où arrive le prochain cadran (animation de glissement).
    @State private var slideEdge: Edge = .trailing
    /// Éléments affichés autour du cadran, propres à chaque cadran (voir `DialDisplay.stored(for:)`).
    @State private var options: DialDisplay
    /// Opacité du cadran : baisse au retournement du latin « Switching » (lever et coucher), puis remonte.
    @State private var dialOpacity = 1.0

    /// Ce qui, d’une seconde à l’autre, signale un retournement : même cadran, autre origine de l’échelle.
    private struct DialFlip: Equatable {
        let dial: DialKind
        let origin: Double
    }

    private var showDescription: Bool { options.contains(.description) }
    private var showReadout: Bool { options.contains(.readout) }
    private var showLegalTime: Bool { options.contains(.legalTime) }
    private var showCondition: Bool { options.contains(.condition) }
    private var showPlace: Bool { options.contains(.place) }
    private var showSkyStrip: Bool { options.contains(.skyStrip) }
    private var showSecondHand: Bool { options.contains(.secondHand) }
    private var showDate: Bool { !options.contains(.dateHidden) }
    private var showLatinName: Bool { !options.contains(.latinNameHidden) }
    /// Le jour de la semaine suit la date. Sous le cadran latin, la date s’affiche toujours avec son jour.
    private var showWeekday: Bool { showDate && (dial.isLatin || options.contains(.weekday)) }

    // MARK: - État de l’interface

    /// Boutons du cadran (chevrons, info, réglages) visibles.
    @State private var controlsVisible = false
    /// Minuterie qui masque les contrôles après `controlsHideDelay`.
    @State private var hideTask: Task<Void, Never>?
    /// Nom du cadran affiché brièvement.
    @State private var titleVisible = false
    /// Minuterie qui efface le nom du cadran après `titleHideDelay`.
    @State private var titleTask: Task<Void, Never>?
    /// Panneau latéral ouvert, s’il y en a un.
    @State private var openPanel: SidePanel?
    /// Barre d’état système visible (iOS et iPadOS). Elle suit les contrôles.
    @State private var statusBarShown = false

    /// Délai avant le masquage automatique des contrôles.
    private static let controlsHideDelay: Duration = .seconds(5)
    /// Durée d’affichage du nom du cadran.
    private static let titleHideDelay: Duration = .seconds(2)

    /// Seconde entière de référence : les ticks tombent sur les secondes pleines de l’horloge système.
    private static let tickAnchor = Date(timeIntervalSince1970: floor(Date.now.timeIntervalSince1970))

    // MARK: - Préférences enregistrées

    /// Apparence propre au cadran affiché (voir `DialLook`), relue quand le cadran ou les préférences changent.
    @State private var look = DialLook.forSavedDial()

    private var dayNight: DayNightStyle { look.dayNight }
    private var handStyle: HandStyle { look.handStyle }
    private var dialBackground: DialBackground { look.dialBackground }

    // Réglages valables pour toute l’app.
    @AppStorage(PrefKey.blackBackground) private var blackBackground = false
    @AppStorage(DisplayKey.keepAwake) private var keepAwake = false

    // MARK: - Tailles de texte (Dynamic Type)

    /// Tailles de départ des textes de l’horloge. Elles suivent le réglage « Larger Text » (iOS, iPadOS).
    /// Sur Mac, SwiftUI n’a pas de Dynamic Type : elles restent fixes.
    /// Lecture de l’heure (option « Time readout ») : l’heure, et le nom de l’heure latine, qui passe en titre
    /// quand les deux sont affichés.
    @ScaledMetric(relativeTo: .largeTitle) private var readoutSize = 28
    @ScaledMetric(relativeTo: .title2) private var latinHourSize = 24
    /// Informations textuelles : nom du cadran, heure légale, condition du ciel.
    @ScaledMetric(relativeTo: .subheadline) private var infoSize = 16
    /// Informations secondaires : lieu, date explorée, boutons de retour.
    @ScaledMetric(relativeTo: .footnote) private var labelSize = 14
    @ScaledMetric(relativeTo: .caption2) private var iconSize = 12
    /// Hauteur réservée au nom du cadran : le cadran ne bouge pas quand il apparaît.
    @ScaledMetric(relativeTo: .subheadline) private var titleHeight = 26

    /// Hauteur minimale réservée à la colonne de l’horloge (cadran d’environ 300 pt et textes dessous).
    @ScaledMetric(relativeTo: .subheadline) private var minClockHeight = 420
    /// Facteur de Dynamic Type appliqué aux hauteurs nécessaires aux panneaux (voir `SettingsTab.panelsNeededHeight`).
    @ScaledMetric(relativeTo: .subheadline) private var panelsScale: CGFloat = 1
    /// Onglet de Settings affiché : il détermine la hauteur dont Details a besoin pour l’accompagner.
    @State private var settingsTab: SettingsTab = .appearance

    // MARK: - Environnement

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverOn
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlOn

    /// Avec VoiceOver ou Switch Control, les contrôles restent affichés : un minuteur n’a pas de sens pour eux.
    private var controlsShown: Bool { controlsVisible || voiceOverOn || switchControlOn }

    // MARK: - Initialisation

    init() {
        LegacyDialMigration.run()
        SkyZonesMigration.run()
        let saved = DialKind(rawValue: UserDefaults.standard.string(forKey: PrefKey.dial) ?? "") ?? .trueSolar
        _dial = State(initialValue: saved)
        _options = State(initialValue: DialDisplay.stored(for: saved))
        _look = State(initialValue: DialLook.stored(for: saved))
    }

    /// Relit les éléments affichés et l’apparence quand les préférences changent (par exemple depuis un panneau).
    /// Si le cadran affiché vient d’être désactivé, passe au cadran actif suivant.
    private func reloadOptions() {
        let new = DialDisplay.stored(for: dial)
        if new != options { options = new }
        let newLook = DialLook.stored(for: dial)
        if newLook != look { look = newLook }
        if !EnabledDials.isEnabled(dial) {
            slideEdge = .trailing
            withAnimation(.easeInOut(duration: 0.35)) {
                dial = EnabledDials.next(after: dial)
            }
        }
    }

    // MARK: - Corps

    var body: some View {
        // Un tick par seconde : toute la mise en page est recalculée à chaque seconde pleine.
        TimelineView(.periodic(from: Self.tickAnchor, by: 1)) { context in
            content(at: context.date)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .stableTopInset()
        // Un tap en dehors du cadran affiche l’interface, ou ferme le panneau ouvert s’il y en a un.
        // Le geste du cadran (plus interne), ceux des boutons et celui des panneaux ont la priorité.
        .contentShape(Rectangle())
        .onTapGesture { tapOutside() }
        .background(blackBackground ? Palette.pageBlack : Palette.pageBackgroundDefault)
        .hidesStatusBar(!statusBarShown)
        // Flèches gauche et droite (Mac, clavier externe) : changent de cadran; Esc : ferme le panneau ouvert.
        .dialKeyboardNavigation(onStep: { go($0) }, onEscape: { closeOpenPanel() })
        .focusedSceneValue(\.clockActions, clockActions)
        .onChange(of: memory) { _, newMemory in
            PlaceStore.save(newMemory)
        }
        .onChange(of: dial) { _, newDial in
            options = DialDisplay.stored(for: newDial)
            look = DialLook.stored(for: newDial)
            UserDefaults.standard.set(newDial.rawValue, forKey: PrefKey.dial)
            showTitle()
            AccessibilityNotification.Announcement(String(localized: newDial.spokenTitle)).post()
        }
        .onChange(of: keepAwake) { _, on in KeepAwake.set(on) }
        .onChange(of: scenePhase) { _, phase in
            KeepAwake.set(keepAwake && phase == .active)
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
            reloadOptions()
        }
        .onAppear {
            KeepAwake.set(keepAwake)
            // Au lancement : interface et nom du cadran visibles brièvement.
            revealControls()
            showTitle()
        }
    }

    // MARK: - Calcul de l’heure

    /// Heure légale (avec les secondes) dans le fuseau donné, au format des réglages régionaux.
    private static func legalTimeText(_ instant: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        formatter.dateStyle = .none
        formatter.timeStyle = .medium
        return formatter.string(from: instant)
    }

    // MARK: - Contenu

    /// Toute la mise en page pour l’instant `date` (fourni par le `TimelineView`, une fois par seconde).
    /// 1. Détermine l’instant à afficher : heure ou date explorée, sinon l’heure réelle (dans le fuseau du lieu affiché).
    /// 2. Calcule l’état de l’horloge et tout ce qui en découle (anneau, bande, détails, ciel).
    /// 3. Dispose l’horloge et, s’il y en a un, le panneau ouvert (côte à côte en large, empilés en étroit).
    private func content(at liveDate: Date) -> some View {
        let date = ScreenshotClock.apply(liveDate)
        let placeZone = activePlace.timeZone ?? .current
        let instant: Date
        if let timeExploration {
            // Heure murale : fixée à la main, ou celle du lieu affiché (l’horloge tourne) avec la date choisie.
            instant = timeExploration.instant(now: date, reference: placeZone, in: placeZone)
        } else {
            // Sans heure ni date explorées, même pour un lieu exploré : l’instant réel, donc l’heure légale du lieu.
            instant = date
        }
        let input = activePlace.input(at: instant, dial: dial, layout: look.layout(for: dial))
        let state = ClockCalculator.state(for: input)
        // Version jour ou nuit du cadran (symbole, teinte du jour) : réglage « Night starts at ».
        let phase = DialPhase.resolve(state: state, input: input, startsAt: look.nightStart)
        let ring = SkyRingCalculator.frame(
            for: state, input: input, config: look.ring,
            isExploring: isExploring || isTimeFixed).fadedRing
        let strip = SkyStripCalculator.strip(for: state, input: input)
        let details = TimeDetailsCalculator.details(for: state, input: input)
        // Les conditions « jour » et « nuit » ne méritent pas de texte : seules les autres sont affichées.
        let condition = SkyConditionCalculator.condition(for: state, input: input)
        let shownCondition: SkyCondition? = condition.flatMap { $0 == .day || $0 == .night ? nil : $0 }
        // Trotteuse : seulement sur l’heure légale ; figée seulement si l’heure est fixée à la main.
        let secondHand: SecondHandMode = state.isLegalTime && showSecondHand
            ? ((timeExploration?.timeFixed ?? false) ? .frozen : .live(date))
            : .hidden
        // Hors exploration, l’heure légale en texte n’est utile que sur les cadrans qui ne l’affichent pas déjà.
        // En exploration, `legalTime` devient la ligne complète « date, heure légale » : l’heure est omise
        // seulement sur le cadran légal quand la lecture numérique la donne déjà.
        let legalTime: String?
        if isExploring || isTimeFixed {
            legalTime = ExplorationText.line(instant, in: placeZone,
                                             withTime: !state.isLegalTime || !showReadout)
        } else if showLegalTime && !state.isLegalTime {
            legalTime = Self.legalTimeText(instant, in: placeZone)
        } else {
            legalTime = nil
        }
        // Cadran latin : la date se lit sous le cadran. Autres cadrans : fenêtres du quantième et du jour.
        let dateInDial = !dial.isLatin
        let shownDay: Int? = showDate ? ClockCalculator.dayOfMonth(for: state, input: input) : nil
        let shownWeekday: Int? = showWeekday ? ClockCalculator.weekday(for: state, input: input) : nil
        let dayOfMonth: Int? = dateInDial ? shownDay : nil
        let weekday: Int? = dateInDial ? shownWeekday : nil
        let dateLine: String? = dateInDial ? nil : DialDateText.line(weekday: shownWeekday, day: shownDay)

        return VStack(spacing: 12) {
            GeometryReader { geo in
                // Écran large : horloge et panneau côte à côte. Écran étroit : l’un au-dessus de l’autre.
                let wide = geo.size.width > geo.size.height
                let short = geo.size.height < 380
                let layout = wide
                    ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                    : AnyLayout(VStackLayout(spacing: 12))
                layout {
                    clockColumn(state: state, ring: ring, secondHand: secondHand, legalTime: legalTime,
                                strip: strip, condition: shownCondition, dayOfMonth: dayOfMonth,
                                weekday: weekday, dateLine: dateLine, compact: short)
                    if let openPanel {
                        // Hauteur laissée aux panneaux quand l’horloge garde sa taille minimale :
                        // à côté de l’horloge (écran large), ou en dessous (écran étroit, 12 pt d’écart).
                        panelColumn(openPanel, details: details,
                                    autoDetails: (wide ? geo.size.height
                                                       : geo.size.height - minClockHeight - 12)
                                        >= settingsTab.panelsNeededHeight * panelsScale)
                            .id(openPanel)
                            .frame(width: wide ? 300 : nil)
                            // Écran étroit : le panneau ne s’étire pas sur toute la largeur (libellés et
                            // interrupteurs resteraient trop éloignés sur un grand iPad).
                            .frame(maxWidth: wide ? nil : 440)
                            .transition(reduceMotion
                                        ? .opacity
                                        : .move(edge: wide ? .trailing : .bottom).combined(with: .opacity))
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .padding(16)
        .environment(\.dialPhase, phase)
        .onChange(of: DialFlip(dial: dial, origin: state.originDeg)) { old, new in
            guard old.dial == new.dial else { return }
            dialOpacity = 0.25
            withAnimation(.easeOut(duration: reduceMotion ? 0.3 : 0.9)) { dialOpacity = 1 }
        }
}

    // MARK: - Colonne de l’horloge

    /// Le cadran et tout ce qui l’entoure, de haut en bas : nom, cadran, heure, heure légale,
    /// condition du ciel, bande du ciel, lieu, date explorée, boutons de retour.
    /// `compact` réduit la bande du ciel quand la hauteur manque.
    private func clockColumn(state: ClockState, ring: SkyRing, secondHand: SecondHandMode,
                             legalTime: String?, strip: SkyStrip?, condition: SkyCondition?,
                             dayOfMonth: Int?, weekday: Int?, dateLine: String?,
                             compact: Bool) -> some View {
        VStack(spacing: 8) {
            titleLabel
            dialArea(state: state, ring: ring, secondHand: secondHand, dayOfMonth: dayOfMonth,
                     weekday: weekday)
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
                        Text(state.displayText)
                            .font(.system(size: nameShown ? infoSize : readoutSize, weight: .light))
                            .monospacedDigit()
                            .foregroundStyle(nameShown ? Palette.textMid : Palette.gold)
                    }
                }
                .transition(.opacity)
            }
            if let legalTime, !(isExploring || isTimeFixed) {
                Text(verbatim: legalTime)
                    .font(.system(size: infoSize))
                    .monospacedDigit()
                    .foregroundStyle(Palette.textMid)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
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
                             maxWidth: compact ? 300 : 560)
                    .padding(.top, compact ? 0 : 4)
                    .transition(.opacity)
            }
            if showPlace || isExploring {
                placeLabel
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
                HStack(spacing: 8) {
                    if isExploring {
                        Button(action: endExploration) {
                            Label("Back to main location", systemImage: "arrow.uturn.backward")
                        }
                    }
                    if isTimeFixed {
                        Button(action: endTimeExploration) {
                            Label("Back to now", systemImage: "clock.arrow.circlepath")
                        }
                    }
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
        .animation(.easeInOut(duration: 0.3), value: condition != nil)
        .animation(.easeInOut(duration: 0.3), value: showLatinName)
        .animation(.easeInOut(duration: 0.3), value: dateLine != nil)
}

    /// Nom du lieu ; jumelles et or quand le lieu est exploré.
    private var placeLabel: some View {
        HStack(spacing: 4) {
            if isExploring {
                Image(systemName: "binoculars")
                    .font(.system(size: iconSize))
            }
            Text(activePlace.label)
        }
        .font(.system(size: labelSize))
        .foregroundStyle(isExploring ? Palette.gold : Palette.textDim)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func endExploration() {
        withAnimation(.easeInOut(duration: 0.3)) {
            exploration = nil
        }
    }

    private func endTimeExploration() {
        withAnimation(.easeInOut(duration: 0.3)) {
            timeExploration = nil
        }
    }

    /// Nom du cadran au-dessus du cadran. Toujours affiché si l’option Description est activée,
    /// sinon seulement pendant `titleHideDelay` après un tap sur le cadran ou un changement de cadran.
    /// Sa hauteur est fixe : le cadran ne bouge pas quand il apparaît ou disparaît.
    private var titleLabel: some View {
        Text(String(localized: dial.screenTitle))
            .font(.system(size: infoSize))
            .foregroundStyle(Palette.textMid)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(height: titleHeight)
            .opacity(showDescription || titleVisible ? 1 : 0)
            .animation(.easeInOut(duration: 0.3), value: titleVisible)
            .animation(.easeInOut(duration: 0.3), value: showDescription)
    }

    // MARK: - Cadran

    /// Le cadran (un carré centré dans la zone disponible) et, par-dessus, les boutons.
    ///
    /// Deux zones sont distinguées :
    /// - le disque du cadran reçoit le tap et le balayage (`contentShape(Circle())`) ;
    /// - tout le reste, y compris les coins du carré, relève du tap de l’écran (voir `body`).
    /// Les boutons sont dans l’`overlay` de la zone entière : ils sont au-dessus du cadran quand ils sont visibles.
    private func dialArea(state: ClockState, ring: SkyRing, secondHand: SecondHandMode,
                          dayOfMonth: Int?, weekday: Int?) -> some View {
        GeometryReader { geo in
            let side = max(0, min(geo.size.width, geo.size.height))
            ZStack {
                DialView(state: state, ring: ring, dayNight: dayNight, background: dialBackground,
                         handStyle: handStyle, secondHand: secondHand, dayOfMonth: dayOfMonth,
                         weekday: weekday)
                    .opacity(dialOpacity)
                    .id(dial)
                    // Changement de cadran : glissement, ou simple fondu si Reduce Motion est actif.
                    .transition(reduceMotion ? .opacity : .push(from: slideEdge))
            }
            .frame(width: side, height: side)
            .clipped()
            .contentShape(Circle())
            .gesture(swipe)
            .onTapGesture { tapDial() }
            // VoiceOver : le cadran est un seul élément, avec son nom, l’heure affichée et deux actions.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: dial.spokenTitle))
            .accessibilityValue(spokenValue(for: state))
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityAction(named: "Next Dial") { go(1) }
            .accessibilityAction(named: "Previous Dial") { go(-1) }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .overlay {
            DialControls(isVisible: controlsShown,
                         openPanel: openPanel,
                         showsChevrons: EnabledDials.enabledCount > 1,
                         onPrevious: { revealControls(); go(-1) },
                         onNext: { revealControls(); go(1) },
                         onSettings: { toggle(.settings) },
                         onInfo: { toggle(.details) })
        }
    }

    /// Ce que VoiceOver lit pour le cadran : l’heure affichée, plus le nom de l’heure latine s’il y en a un.
    private func spokenValue(for state: ClockState) -> String {
        if state.effectiveStyle != .solar, let latinHour = state.latinHour {
            return "\(state.displayText), \(latinHour.fullName)"
        }
        return state.displayText
    }

    // MARK: - Gestes et navigation

    /// Ce que la barre de menus peut faire sur cette fenêtre (voir `ClockCommands`).
    /// Comme les flèches du clavier, « Next/Previous Dial » n’affichent que le nom du cadran.
    private var clockActions: ClockActions {
        ClockActions(nextDial: { go(1) },
                     previousDial: { go(-1) },
                     toggleSettings: { toggle(.settings) },
                     toggleDetails: { toggle(.details) },
                     isDetailsOpen: openPanel == .details)
    }

    /// Tap sur le cadran : masque l’interface si elle est affichée et montre le nom du cadran.
    private func tapDial() {
        if controlsVisible { hideControls() }
        showTitle()
    }

    /// Tap en dehors du cadran et des panneaux : ferme le panneau ouvert, sinon affiche l’interface.
    private func tapOutside() {
        if let openPanel {
            toggle(openPanel)
        } else {
            revealControls()
        }
    }

    /// Touche Esc (Mac) : ferme le panneau ouvert. Renvoie faux s’il n’y en a pas.
    private func closeOpenPanel() -> Bool {
        guard let openPanel else { return false }
        toggle(openPanel)
        return true
    }

    /// Balayage horizontal sur le disque. Il faut un geste net : plus de 60 pt, et nettement plus
    /// horizontal que vertical, pour ne pas confondre avec un tap ou un défilement.
    private var swipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 60, abs(dx) > 2 * abs(dy) else { return }
                go(dx < 0 ? 1 : -1)
            }
    }

    /// Ouvre le panneau demandé, ou le ferme s’il est déjà ouvert.
    /// À l’ouverture, l’interface est affichée ; à la fermeture, elle disparaît aussitôt.
    private func toggle(_ panel: SidePanel) {
        let isClosing = openPanel == panel
        withAnimation(.easeInOut(duration: 0.3)) {
            openPanel = isClosing ? nil : panel
        }
        if isClosing {
            hideControls()
        } else {
            revealControls()
        }
    }

    /// Colonne des panneaux. En exploration (lieu ou temps), Details accompagne Settings pour voir les écarts,
    /// s’il y a assez de place (`autoDetails`). Sinon, le bouton ⓘ le montre à la place de Settings.
    @ViewBuilder
    private func panelColumn(_ panel: SidePanel, details: TimeDetails, autoDetails: Bool) -> some View {
        VStack(spacing: 12) {
            if panel == .details || (autoDetails && (isExploring || isTimeFixed)) {
                DetailsPanel(details: details,
                             onClose: nil)
            }
            if panel == .settings {
                SettingsPanel(memory: $memory, exploration: $exploration,
                              timeExploration: $timeExploration,
                              timeZone: activePlace.timeZone ?? .current,
                              tab: $settingsTab)
            }
        }
        // Un tap dans un panneau ne le ferme pas : il ne remonte pas au tap de l’écran.
        .contentShape(Rectangle())
        .onTapGesture {}
        // VoiceOver (geste « Escape ») : ferme le panneau.
        .accessibilityAction(.escape) { toggle(panel) }
    }

    /// step > 0 : cadran actif suivant (la vue entre par la droite) ; step < 0 : précédent.
    /// Les cadrans désactivés sont sautés ; s’il n’y en a qu’un d’actif, rien ne se passe.
    /// N’affiche pas l’interface : le nom du cadran apparaît via `onChange(of: dial)`.
    /// Les chevrons appellent `revealControls()` avant, pour relancer le minuteur de l’interface.
    private func go(_ step: Int) {
        let target = step > 0 ? EnabledDials.next(after: dial) : EnabledDials.previous(before: dial)
        guard target != dial else { return }
        slideEdge = step > 0 ? .trailing : .leading
        // Court délai : `slideEdge` doit être pris en compte avant le début de l’animation.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(40))
            withAnimation(.easeInOut(duration: 0.35)) {
                dial = target
            }
        }
    }

    // MARK: - Minuteries de l’interface

    /// Affiche les contrôles puis les masque après `controlsHideDelay` sans activité.
    /// La status bar suit les contrôles, mais reste affichée tant qu’un panneau est ouvert.
    private func revealControls() {
        controlsVisible = true
        statusBarShown = true
        hideTask?.cancel()
        hideTask = Task { @MainActor in
            try? await Task.sleep(for: Self.controlsHideDelay)
            guard !Task.isCancelled else { return }
            hideControls()
        }
    }

    /// Masque aussitôt les contrôles. La status bar reste affichée tant qu’un panneau est ouvert.
    private func hideControls() {
        hideTask?.cancel()
        controlsVisible = false
        if openPanel == nil { statusBarShown = false }
    }

    /// Affiche le nom du cadran puis l’efface après `titleHideDelay`.
    private func showTitle() {
        titleVisible = true
        titleTask?.cancel()
        titleTask = Task { @MainActor in
            try? await Task.sleep(for: Self.titleHideDelay)
            guard !Task.isCancelled else { return }
            titleVisible = false
        }
    }
}

#Preview {
    ClockScreen()
}

// MARK: - Aides propres à l’écran

private extension View {
    /// iOS/iPadOS : masque la barre d’état système. No-op sur macOS.
    @ViewBuilder
    func hidesStatusBar(_ hidden: Bool) -> some View {
        #if os(iOS)
        self
            .statusBarHidden(hidden)
            .animation(.easeInOut(duration: 0.3), value: hidden)
        #else
        self
        #endif
    }

    /// iPad : ignore la safe area haute pour que la mise en page ne bouge pas quand la status bar apparaît.
    @ViewBuilder
    func stableTopInset() -> some View {
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .pad {
            self.ignoresSafeArea(.container, edges: .top)
        } else {
            self
        }
        #else
        self
        #endif
    }
}

private extension DialKind {
    /// Nom court affiché brièvement à l’écran.
    var screenTitle: LocalizedStringResource {
        switch self {
        case .trueSolar: "True solar time"
        case .meanSolar: "Mean solar time"
        case .latin: "Latin hours"
        case .legal: "Legal time"
        }
    }

    /// Description complète, annoncée par VoiceOver.
    var spokenTitle: LocalizedStringResource {
        switch self {
        case .trueSolar: "True solar time"
        case .meanSolar: "Mean solar time"
        case .latin: "Latin hours"
        case .legal: "Legal time"
        }
    }
}
