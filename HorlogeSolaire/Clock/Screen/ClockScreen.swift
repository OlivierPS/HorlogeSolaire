import SwiftUI
import SolarCore

/// Écran principal : l’horloge, ses informations annexes et les panneaux latéraux.
///
/// Organisation du fichier :
/// 1. État et réglages (ce qui change, ce qui est mémorisé).
/// 2. `body` : cycle de vie et réactions aux changements.
/// 3. `content(at:)` : calcul de l’état de l’horloge à un instant donné, puis mise en page.
/// 4. Mise en page : les sous-vues `ClockColumn`, `DialArea` et `PanelColumn` sont dans des fichiers voisins.
/// 5. Gestes de l’écran (tap) et navigation entre slots (le balayage est dans `DialArea`).
/// 6. Minuteries de l’interface (contrôles, nom du slot).
///
/// Principe d’interaction : le cadran et le reste de l’écran sont deux zones distinctes.
/// - Tap sur le cadran : masque l’interface si elle est affichée, montre la ligne d’identité complète du slot
///   (nom, lieu, type d’heure).
/// - Balayage sur le cadran : change de slot, et montre la forme compacte de la ligne (le nom, sinon le lieu hors
///   Home et le type d’heure), comme l’option « Slot title ».
/// - Tap en dehors du cadran : affiche toute l’interface (contrôles, barre d’état).
struct ClockScreen: View {

    // MARK: - Données (lieux et temps)

    /// Les lieux enregistrés : Home location (lieu de référence) et lieux mémorisés.
    @State private var memory = PlaceStore.load()
    /// Lieu exploré, temporaire (jamais enregistré). nil hors exploration.
    @State private var exploration: PlaceRecord?
    /// Date et heure fixées à la main, temporaires. nil = heure réelle.
    @State private var timeExploration: TimeExploration?

    private var isExploring: Bool { exploration != nil }
    private var isTimeFixed: Bool { timeExploration != nil }
    /// Lieu utilisé pour tous les calculs : le lieu exploré s’il y en a un, sinon le lieu du slot
    /// (le sien, sinon Home).
    private var activePlace: PlaceRecord { exploration ?? slot.resolvedPlace(home: memory.main) }
    /// Le lieu du slot affiché : le sien, sinon Home.
    private var slotPlace: PlaceRecord { slot.resolvedPlace(home: memory.main) }
    /// Vrai si l’horloge affiche, en exploration, un autre lieu que celui du slot : « Use for this slot » est proposé.
    private var canUseForSlot: Bool { exploration.map { !$0.isSamePlace(as: slotPlace) } ?? false }
    /// Vrai si le lieu affiché est Home : la forme compacte de la ligne d’identité l’omet.
    private var placeIsHome: Bool { activePlace.isSamePlace(as: memory.main) }

    // MARK: - Slot affiché

    /// La liste des slots, partagée par toutes les fenêtres (voir `HorlogeSolaireApp`).
    @Environment(ClockSlotStore.self) private var store
    /// Slot affiché dans cette fenêtre. Chaque changement est mémorisé comme dernier slot affiché
    /// (`ClockSlotStore.select`), pour le prochain lancement et les nouvelles fenêtres.
    @State private var slot: ClockSlot
    /// Le type d’heure du slot affiché.
    private var timeType: TimeType { slot.timeType }
    /// Côté d’où arrive le prochain slot (animation de glissement).
    @State private var slideEdge: Edge = .trailing
    /// Éléments affichés autour du cadran, propres à chaque slot (voir `DialDisplay.stored(for:)`).
    @State private var options: DialDisplay
    /// Opacité du cadran : baisse au retournement du latin « Switching » (lever et coucher), puis remonte.
    @State private var dialOpacity = 1.0

    /// Ce qui, d’une seconde à l’autre, signale un retournement : même slot, autre origine de l’échelle.
    private struct DialFlip: Equatable {
        let slotID: String
        let origin: Double
    }

    private var showDescription: Bool { options.contains(.description) }
    private var showReadout: Bool { options.contains(.readout) }
    private var showLegalTime: Bool { options.contains(.legalTime) }
    private var showLegalTimeSeconds: Bool { options.contains(.legalTimeSeconds) }
    private var showSolarTime: Bool { options.contains(.solarTime) }
    private var showSecondHand: Bool { options.contains(.secondHand) }
    private var showDate: Bool { !options.contains(.dateHidden) }
    /// Le jour de la semaine suit la date. Sous le cadran latin, la date s’affiche toujours avec son jour.
    private var showWeekday: Bool { showDate && (timeType.isLatin || options.contains(.weekday)) }

    // MARK: - État de l’interface

    /// Boutons du cadran (chevrons, info, réglages) visibles.
    @State private var controlsVisible = false
    /// Minuterie qui masque les contrôles après `controlsHideDelay`.
    @State private var hideTask: Task<Void, Never>?
    /// Nom du slot affiché brièvement.
    @State private var titleVisible = false
    /// Minuterie qui efface le nom du slot après `titleHideDelay`.
    @State private var titleTask: Task<Void, Never>?
    /// Vrai pendant que la ligne d’identité est complète (après un tap sur le cadran) ; faux : forme compacte.
    @State private var titleDetailed = false
    /// Panneaux latéraux ouverts (Details, Settings), indépendants l’un de l’autre.
    @State private var openPanels: Set<SidePanel> = []
    /// Barre d’état système visible (iOS et iPadOS). Elle suit les contrôles.
    @State private var statusBarShown = false

    /// Délai avant le masquage automatique des contrôles.
    private static let controlsHideDelay: Duration = .seconds(5)
    /// Durée d’affichage de la ligne d’identité du slot (tap sur le cadran, changement de slot) : elle a plus à lire
    /// que le seul nom.
    private static let titleHideDelay: Duration = .seconds(3)

    /// Seconde entière de référence : les ticks tombent sur les secondes pleines de l’horloge système.
    private static let tickAnchor = Date(timeIntervalSince1970: floor(Date.now.timeIntervalSince1970))

    // MARK: - Préférences enregistrées

    /// Apparence propre au slot affiché (voir `DialLook`), relue quand le slot ou les préférences changent.
    @State private var look: DialLook

    // Réglages valables pour toute l’app.
    @AppStorage(PrefKey.blackBackground) private var blackBackground = false
    @AppStorage(DisplayKey.keepAwake) private var keepAwake = false

    // MARK: - Panneaux

    /// Onglet de Settings affiché (mémorisé tant que la fenêtre existe).
    @State private var settingsTab: SettingsTab = .appearance

    // MARK: - Environnement

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverOn
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlOn

    /// Avec VoiceOver ou Switch Control, les contrôles restent affichés : un minuteur n’a pas de sens pour eux.
    private var controlsShown: Bool { controlsVisible || voiceOverOn || switchControlOn }

    // MARK: - Initialisation

    /// `initialSlot` : le dernier slot affiché (voir `ContentView`). Les migrations ont déjà été faites au lancement.
    init(initialSlot: ClockSlot) {
        _slot = State(initialValue: initialSlot)
        _options = State(initialValue: DialDisplay.stored(for: initialSlot))
        _look = State(initialValue: DialLook.stored(for: initialSlot))
    }

    /// Relit les éléments affichés et l’apparence quand les préférences changent (par exemple depuis un panneau).
    /// Si le slot affiché vient d’être désactivé ou supprimé, passe au slot actif suivant.
    private func reloadOptions() {
        guard let current = store.list.slot(id: slot.id), current.isActive else {
            slideEdge = .trailing
            // Slot supprimé : le magasin a déjà choisi son successeur. Slot désactivé : le suivant actif.
            show(store.list.slot(id: slot.id) == nil ? store.currentSlot : store.list.next(after: slot.id))
            return
        }
        if current != slot { slot = current }
        let new = DialDisplay.stored(for: current)
        if new != options { options = new }
        let newLook = DialLook.stored(for: current)
        if newLook != look { look = newLook }
    }

    /// Affiche un slot, avec glissement. Le slot, ses éléments affichés et son apparence changent dans la
    /// même mise à jour : sinon le cadran entrant serait dessiné un instant avec l’apparence du sortant.
    private func show(_ target: ClockSlot) {
        withAnimation(.easeInOut(duration: 0.35)) {
            slot = target
            options = DialDisplay.stored(for: target)
            look = DialLook.stored(for: target)
        }
    }

    /// Affiche un slot choisi dans la liste de l’onglet Slots. Le glissement vient du côté où le slot se
    /// trouve dans la liste. Un slot inactif ou déjà affiché est ignoré.
    private func showFromList(_ target: ClockSlot) {
        guard target.id != slot.id, target.isActive else { return }
        let list = store.list
        if let from = list.index(of: slot.id), let to = list.index(of: target.id) {
            slideEdge = to > from ? .trailing : .leading
        }
        // Court délai : `slideEdge` doit être pris en compte avant le début de l’animation.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(40))
            show(target)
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
        // Flèches gauche et droite (Mac, clavier externe) : changent de slot; Esc : ferme le panneau ouvert.
        .slotKeyboardNavigation(onStep: { go($0) }, onEscape: { closeOpenPanel() })
        .focusedSceneValue(\.clockActions, clockActions)
        .onChange(of: memory) { _, newMemory in
            PlaceStore.save(newMemory)
        }
        .onChange(of: slot.id) { _, newID in
            options = DialDisplay.stored(for: slot)
            look = DialLook.stored(for: slot)
            store.select(newID)
            showTitle()
            AccessibilityNotification.Announcement(slot.spokenSummary(placeName: slotPlace.label)).post()
        }
        // Details change de contenu avec l’exploration : il se referme quand elle commence et quand elle se termine.
        .onChange(of: isExploring || isTimeFixed) { _, _ in
            guard openPanels.contains(.details) else { return }
            withAnimation(.easeInOut(duration: 0.3)) { _ = openPanels.remove(.details) }
            if openPanels.isEmpty { hideControls() }
        }
        // Option « Slot title » activée alors que la ligne est cachée : elle apparaît en forme compacte.
        .onChange(of: showDescription) { _, on in
            if on && !titleVisible { titleDetailed = false }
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
            // Au lancement : interface et nom du slot visibles brièvement.
            revealControls()
            showTitle()
        }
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
        let input = activePlace.input(at: instant, timeType: timeType, layout: look.layout(for: slot))
        let state = ClockCalculator.state(for: input)
        // Version jour ou nuit du cadran (symbole, teinte du jour) : réglage « Night starts at ».
        let phase = DialPhase.resolve(state: state, input: input, startsAt: look.nightStart)
        let ring = SkyRingCalculator.frame(
            for: state, input: input, config: look.ring,
            isExploring: isExploring || isTimeFixed).fadedRing
        let strip = SkyStripCalculator.strip(for: state, input: input)
        // Les détails ne se calculent que quand le panneau Details est ouvert.
        let details: TimeDetails? = openPanels.contains(.details)
            ? TimeDetailsCalculator.details(for: state, input: input)
            : nil
        // Panneau « détails » de l’exploration : pendant une exploration seulement.
        let explorationDetails: ExplorationDetails? = (isExploring || isTimeFixed)
            ? details.flatMap { makeExplorationDetails($0, instant: instant, in: placeZone) }
            : nil
        // Les conditions « jour » et « nuit » ne méritent pas de texte : seules les autres sont affichées.
        let condition = SkyConditionCalculator.condition(for: state, input: input)
        let shownCondition: SkyCondition? = condition.flatMap { $0 == .day || $0 == .night ? nil : $0 }
        // Trotteuse : seulement sur l’heure légale ; figée seulement si l’heure est fixée à la main.
        let capabilities = DialDesignCatalog.design(id: slot.shownDesignID).capabilities
        let secondHand: SecondHandMode = state.isLegalTime && showSecondHand && capabilities.hasSecondHand
            ? ((timeExploration?.timeFixed ?? false) ? .frozen : .live(date))
            : .hidden
        // Secondes en chiffres (à la place du jour de la semaine) : seulement sur l’heure légale, et si le design sait les montrer.
        let numericSeconds = state.isLegalTime && options.secondsMode == .numeric && capabilities.hasNumericSeconds
        // Hors exploration, l’heure légale en texte n’est utile que sur les cadrans qui ne l’affichent pas déjà.
        // En exploration, `legalTime` devient la ligne complète « date, heure légale » : l’heure est omise
        // seulement sur le cadran légal quand la lecture numérique la donne déjà.
        let legalTime: String?
        if isExploring || isTimeFixed {
            legalTime = ExplorationText.line(instant, in: placeZone,
                                             withTime: !state.isLegalTime || !showReadout)
        } else if showLegalTime && !state.isLegalTime {
            legalTime = ClockTimeText.text(instant, timeZone: placeZone, withSeconds: showLegalTimeSeconds)
        } else {
            legalTime = nil
        }
        // Valeur lue par VoiceOver : sans les secondes, comme la lecture numérique (elles changent chaque seconde).
        let legalTimeSpoken: String? = legalTime != nil && showLegalTimeSeconds && !(isExploring || isTimeFixed)
            ? ClockTimeText.text(instant, timeZone: placeZone, withSeconds: false)
            : legalTime
        // Heure solaire vraie en texte : sous un cadran légal seulement, exploration comprise (lieu et instant
        // affichés). Le second état n’est calculé que dans ce cas (mise en page par défaut).
        let solarTime: String? = showSolarTime && state.isLegalTime
            ? ClockCalculator.state(for: activePlace.input(at: instant, timeType: .trueSolar,
                                                           layout: DialLayout())).displayText
            : nil
        // Fenêtres du quantième et du jour : cadrans non latins. Ligne de date sous le cadran : tous les types
        // d’heure, dans le format choisi (réglage « Date » de Additional information), pour le jour de l’échelle affichée.
        let dateInDial = !timeType.isLatin && capabilities.hasDateWindows
        let dayOfMonth: Int? = dateInDial && showDate ? ClockCalculator.dayOfMonth(for: state, input: input) : nil
        // Un design dont le jour suit la date (Sextant) n’a pas de réglage « Weekday » : le jour s’affiche avec la date.
        let shownWeekday = showWeekday || (showDate && capabilities.weekdayFollowsDate)
        let weekday: Int? = dateInDial && shownWeekday ? ClockCalculator.weekday(for: state, input: input) : nil
        let dateLine: String? = options.dateLine == .off ? nil
            : DateLine.text(format: options.dateLine, date: ClockCalculator.shownDate(for: state, input: input))

        return VStack(spacing: 12) {
            GeometryReader { geo in
                // Écran large : horloge et panneau côte à côte. Écran étroit : l’un au-dessus de l’autre.
                let wide = geo.size.width > geo.size.height
                let short = geo.size.height < 380
                let layout = wide
                    ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                    : AnyLayout(VStackLayout(spacing: 12))
                layout {
                    ClockColumn(state: state, strip: strip, condition: shownCondition,
                                legalTime: legalTime, legalTimeSpoken: legalTimeSpoken,
                                solarTime: solarTime, dateLine: dateLine, compact: short,
                                options: options, isExploring: isExploring, isTimeFixed: isTimeFixed,
                                titleSummary: slot.summary(placeName: activePlace.label, isHome: placeIsHome),
                                titleShown: showDescription || titleVisible, titleDetailed: titleDetailed,
                                placeName: activePlace.label, placeIsFixed: slot.place != nil,
                                onEndExploration: endExploration,
                                canUseForSlot: canUseForSlot, onUseForSlot: useExplorationForSlot,
                                onEndTimeExploration: endTimeExploration) {
                        DialArea(state: state, ring: ring, secondHand: secondHand,
                                 dayOfMonth: dayOfMonth, weekday: weekday, numericSeconds: numericSeconds,
                                 look: look, designID: slot.shownDesignID, handsID: slot.handsID,
                                 slotID: slot.id, slotTitle: slot.displayTitle,
                                 dialOpacity: dialOpacity, slideEdge: slideEdge,
                                 controlsShown: controlsShown, openPanels: openPanels,
                                 showsChevrons: store.activeCount > 1,
                                 isExploring: isExploring || isTimeFixed,
                                 onTap: tapDial, onStep: go,
                                 onReveal: revealControls, onToggle: toggle)
                    }
                    if !openPanels.isEmpty {
                        PanelColumn(panels: openPanels, details: details,
                                    explorationDetails: explorationDetails,
                                    detailsMaxHeight: geo.size.height * 0.45,
                                    slot: slot, memory: $memory, exploration: $exploration,
                                    timeExploration: $timeExploration,
                                    timeZone: activePlace.timeZone ?? .current,
                                    settingsTab: $settingsTab,
                                    onClose: { _ = closeOpenPanel() })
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
        .environment(\.showSlot, ShowSlotAction(run: showFromList))
        .onChange(of: DialFlip(slotID: slot.id, origin: state.originDeg)) { old, new in
            guard old.slotID == new.slotID else { return }
            dialOpacity = 0.25
            withAnimation(.easeOut(duration: reduceMotion ? 0.3 : 0.9)) { dialOpacity = 1 }
        }
    }

    // MARK: - Panneau d’exploration

    /// Les valeurs du panneau « détails » d’exploration : repères du jour civil de l’instant affiché, dans le fuseau
    /// du lieu affiché (nil si le lieu est invalide).
    private func makeExplorationDetails(_ details: TimeDetails, instant: Date, in zone: TimeZone) -> ExplorationDetails? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let day = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = day.year, let month = day.month, let dayOfMonth = day.day,
              let events = DayEvents.make(year: year, month: month, day: dayOfMonth, place: activePlace) else {
            return nil
        }
        return ExplorationDetails.make(details: details, events: events)
    }

    // MARK: - Fin de l’exploration

    private func endExploration() {
        withAnimation(.easeInOut(duration: 0.3)) {
            exploration = nil
        }
    }

    /// Fait du lieu exploré le lieu du slot (si c’est Home, le slot suit de nouveau Home), puis met fin à l’exploration :
    /// l’horloge affiche alors le lieu du slot, sans changer de lieu à l’écran. Le slot affiché est mis à jour dans la
    /// même transaction, pour éviter un instant à l’ancien lieu.
    private func useExplorationForSlot() {
        guard let explored = exploration else { return }
        let place: PlaceRecord? = explored.isSamePlace(as: memory.main) ? nil : explored
        guard store.setPlace(place, id: slot.id) else { return }
        // Un lieu propre au slot doit se voir : l’option « Place » est activée (elle reste libre ensuite).
        let shownOptions = place == nil ? options : DialDisplay.enablePlace(for: slot)
        withAnimation(.easeInOut(duration: 0.3)) {
            if let updated = store.list.slot(id: slot.id) { slot = updated }
            options = shownOptions
            exploration = nil
        }
    }

    private func endTimeExploration() {
        withAnimation(.easeInOut(duration: 0.3)) {
            timeExploration = nil
        }
    }

    // MARK: - Gestes et navigation

    /// Ce que la barre de menus peut faire sur cette fenêtre (voir `ClockCommands`).
    /// Comme les flèches du clavier, « Next/Previous Dial » n’affichent que le nom du slot.
    private var clockActions: ClockActions {
        ClockActions(nextSlot: { go(1) },
                     previousSlot: { go(-1) },
                     toggleSettings: { toggle(.settings) },
                     toggleDetails: { toggle(.details) },
                     isDetailsOpen: openPanels.contains(.details))
    }

    /// Tap sur le cadran : masque l’interface si elle est affichée et montre la ligne d’identité complète du slot.
    private func tapDial() {
        if controlsVisible { hideControls() }
        showTitle(detailed: true)
    }

    /// Tap en dehors du cadran et des panneaux : ferme les panneaux ouverts, sinon affiche l’interface.
    private func tapOutside() {
        if openPanels.isEmpty {
            revealControls()
        } else {
            closeAllPanels()
        }
    }

    /// Touche Esc (Mac) : ferme le panneau du dessus (Details, puis Settings). Renvoie faux s’il n’y en a pas.
    private func closeOpenPanel() -> Bool {
        guard let panel = [SidePanel.details, .settings].first(where: { openPanels.contains($0) }) else { return false }
        toggle(panel)
        return true
    }

    /// Ouvre le panneau demandé, ou le ferme s’il est déjà ouvert, sans toucher à l’autre.
    /// À l’ouverture, l’interface est affichée ; quand le dernier panneau se ferme, elle disparaît aussitôt.
    private func toggle(_ panel: SidePanel) {
        withAnimation(.easeInOut(duration: 0.3)) {
            if openPanels.contains(panel) {
                openPanels.remove(panel)
            } else {
                openPanels.insert(panel)
            }
        }
        if openPanels.isEmpty {
            hideControls()
        } else {
            revealControls()
        }
    }

    /// Ferme tous les panneaux ouverts, et l’interface avec eux.
    private func closeAllPanels() {
        withAnimation(.easeInOut(duration: 0.3)) {
            openPanels = []
        }
        hideControls()
    }

    /// step > 0 : slot actif suivant (la vue entre par la droite) ; step < 0 : précédent.
    /// Les slots désactivés sont sautés ; s’il n’y en a qu’un d’actif, rien ne se passe.
    /// N’affiche pas l’interface : le nom du slot apparaît via `onChange(of: slot.id)`.
    /// Les chevrons appellent `revealControls()` avant, pour relancer le minuteur de l’interface.
    private func go(_ step: Int) {
        let target = step > 0 ? store.list.next(after: slot.id) : store.list.previous(before: slot.id)
        guard target.id != slot.id else { return }
        slideEdge = step > 0 ? .trailing : .leading
        // Court délai : `slideEdge` doit être pris en compte avant le début de l’animation.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(40))
            show(target)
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
        if openPanels.isEmpty { statusBarShown = false }
    }

    /// Affiche la ligne d’identité du slot (complète si `detailed`, sinon compacte) puis l’efface après
    /// `titleHideDelay`. Avec l’option « Slot title », la ligne reste affichée et revient à la forme compacte.
    private func showTitle(detailed: Bool = false) {
        titleDetailed = detailed
        titleVisible = true
        titleTask?.cancel()
        titleTask = Task { @MainActor in
            try? await Task.sleep(for: Self.titleHideDelay)
            guard !Task.isCancelled else { return }
            titleVisible = false
            // Sans l’option, la ligne s’efface telle qu’elle est (pas de changement de texte pendant le fondu).
            if showDescription { titleDetailed = false }
        }
    }
}

#Preview {
    let store = ClockSlotStore(defaults: UserDefaults(suiteName: "preview.ClockScreen")!)
    ClockScreen(initialSlot: store.currentSlot)
        .environment(store)
}
