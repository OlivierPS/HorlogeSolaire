# Architecture ⬩ Analog Solar Clock

Ce document décrit comment l’app est construite et pourquoi. Il sert de point de départ à chaque nouveau chantier, et de guide à qui lit le code pour la première fois. Il est à jour au 28 décembre 2026, sur la branche `v2`, après la refonte de l’anneau du ciel (`SkyRingConfig`), le renommage de `DialKind` en `TimeType`, la mise en place des slots (modèle, magasin, migration, écran), la refonte du panneau Settings en quatre onglets et la gestion des slots dans l’interface.

Le code et ses commentaires sont en français ; les textes de l’interface sont en anglais, avec une traduction française dans le catalogue de chaînes.

Vocabulaire : le §11 (Lexique) fixe le sens des mots *Dial*, *Time type*, *Slot*, etc. Dans le code actuel, le mot « cadran » (et l’étiquette `dial:`) désigne encore un `TimeType` à de nombreux endroits (`DialLook`, `DialDisplay`, `ClockScreen`, commentaires). Ce vocabulaire se corrige au fil de la version 2.

## 1. Vue d’ensemble

L’app a deux couches.

- **`SolarCore`** : un paquet Swift sans aucun code d’interface. Il calcule tout (position du Soleil, heures, anneau du ciel, détails) à partir d’un lieu et d’un instant. Licence MIT, avec ses tests.
- **`HorlogeSolaire`** : l’app SwiftUI (macOS, iOS, iPadOS). Elle lit les préférences, appelle SolarCore et dessine.

Le flux d’une seconde d’horloge est le suivant.

```
instant + lieu (PlaceRecord) + slot affiché (ClockSlot) et ses réglages (UserDefaults)
  → ClockInput                          (SolarCore, Model)
  → ClockCalculator.state → ClockState  (SolarCore, Calculation)
  → SkyRingCalculator.frame (SkyRingConfig → SkyRingFrame : anneau + opacité),
    SkyStripCalculator, TimeDetailsCalculator, SkyConditionCalculator,
    DialPhase.resolve (jour ou nuit, selon NightStart)
  → DialView (Canvas) et textes de ClockScreen
```

## 2. Arborescence

| Chemin | Rôle |
| --- | --- |
| `SolarCore/Sources/SolarCore/Calculation` | Éphéméride, heures, heures latines, zones du ciel (`SkyZones`), bande (`SkyStripCalculator`), opacité de l’anneau (`SkyRingOpacity`), détails |
| `SolarCore/Sources/SolarCore/Model` | Types : `ClockInput`, `ClockState`, `TimeType`, `DialLayout` (avec `CycleHours` et `ZeroPosition`), `DialPhase`, `NightStart`, `PlaceRecord`, `SkyRing`, `LatinHour`, `ClockSlot`, `ClockSlotList`, `LegacyDial`, `LegacySkyValues`, `LegacySlotMigration` |
| `SolarCore/Sources/SolarCore` (racine) | `RingVisibility.swift` (`RingVisibility`, `RingTransitionDuration`, `SkyRingConfig`), `TwilightLimit.swift`, `SkyTransition.swift` (`SkyTransition`, `SkyTransitions`), `SkyRingCalculator+Config.swift`, `SkyCondition.swift` |
| `SolarCore/Sources/SolarCore/Time`, `Formatting`, `Color` | Fuseaux, formats, couleurs |
| `SolarCore/Tests/SolarCoreTests` | Tests unitaires, valeurs de référence (Meeus, six latitudes) |
| `HorlogeSolaire/Clock` | Écran principal (`ClockScreen`), commandes de menu, contrôles et navigation du cadran, exploration du temps, bande du ciel, titres des slots (`ClockSlot+Title`), action d’affichage d’un slot (`ShowSlotAction`) |
| `HorlogeSolaire/Panels` | Panneaux latéraux : Settings (onglets Look, Explore, Slots, Settings), Details ; liste des slots actifs et bouton de gestion (`SlotsSettings`), sheet de gestion des slots (`SlotsSheet`) ; section ouvrable (`PanelDisclosureStyle`, `PanelSectionLabel`) et composants communs |
| `HorlogeSolaire/Place` | Lieux : catalogue de villes, recherche, saisie, mémoires (`PlaceStore`), localisation |
| `HorlogeSolaire/Dial` | Dessin du cadran (`DialView`), aiguilles, trotteuse, graduations |
| `HorlogeSolaire/Settings` | Préférences et slots : clés (`PrefKey`, `DisplayKey`), `DialLook`, `DialDisplay`, inventaire des réglages d’un slot (`SlotSettingsKeys`), magasin (`ClockSlotStore`), migrations |
| `HorlogeSolaire/Theme` | `Palette`, `DialTheme`, couleurs OKLCH |
| `HorlogeSolaireTests` | Tests de l’app (Swift Testing) et instantanés |
| `Tools/make_cities.py` | Fabrique le JSON des villes (GeoNames) |
| `Scripts/screenshot-prep.sh` | Préparation des captures |
| `docs/` | Guide de l’utilisateur (MkDocs, publié sur GitHub Pages) |

## 3. Le type d’heure et la mise en page

### Quatre types d’heure, deux mises en page

`TimeType` (ex-`DialKind`) compte quatre cas, dans l’ordre de défilement : `trueSolar`, `meanSolar`, `latin`, `legal`. Les valeurs brutes (`rawValue`) forment les suffixes des clés de préférences : elles ne changent jamais.

Un type d’heure se déduit de trois propriétés : `style` (`.solar` ou `.latinIndex`), `solarMode` (`.trueTime` ou `.meanTime`) et `usesLegalTime`. Elles recouvrent deux axes distincts :

- le système d’heures : normales (`.solar`) ou latines (`.latinIndex`) ;
- l’échelle de temps : solaire vraie, solaire moyenne ou légale. Le type latin utilise le temps solaire vrai (`solarMode` vaut `.trueTime`, `usesLegalTime` est faux).

Le passage de 12 h à 24 h n’est **pas** un type d’heure de plus : c’est une mise en page (`DialLayout`), choisie séparément pour chaque type d’heure. Ce choix évite de doubler la liste, et chaque type garde ses propres réglages.

```
DialLayout { cycleHours: .twelve | .twentyFour,
             zeroPosition: ZeroPosition?,   // nil = origine habituelle
             minuteHand: Bool }             // solaire 24 h : deux aiguilles
```

`ClockInput.init(…dial:layout:)` (dans `TimeType.swift`) traduit un type d’heure et sa mise en page en un `ClockInput` complet.

### Origine de l’échelle

`ZeroPosition` (`top`, `right`, `bottom`, `left`, `switching`) donne l’origine de l’échelle (angle 0° en haut, sens horaire). `ClockInput.resolvedZeroPosition` donne la valeur effective, et `ClockState.originDeg` l’angle effectif.

| Type d’heure | 12 h | 24 h |
| --- | --- | --- |
| Solaire et légal | 12 en haut | 00:00 en bas (midi en haut) ; au choix en haut ou en bas |
| Latin | Heure 0 en bas ; au choix en haut, en bas ou « switching » | Lever à gauche, midi en haut ; imposé |

`TimeType.allowsZeroPositionChoice(cycleHours:)` dit où ce choix est proposé : le latin de 12 h et les solaires de 24 h. `TimeType.allowsTwoHandsChoice(cycleHours:)` dit où le nombre d’aiguilles est un choix : les solaires de 24 h. Un solaire de 12 h a aujourd’hui toujours deux aiguilles ; le latin n’a qu’un index. Ces deux règles décrivent le dessin de la version 1, pas une limite voulue du modèle : seul le latin impose une seule aiguille (voir §8).

### Le zéro « switching »

Il est réservé au latin de 12 h. L’heure 0 est en bas tant que le Soleil est levé (τ < 12) et en haut tant qu’il est couché : midi reste en haut et minuit en bas, comme sur un solaire de 24 h. Le cadran se retourne donc de 180° au lever et au coucher.

- `ZeroPosition.switching.degrees` vaut la valeur de jour (180°). L’angle effectif dépend de l’heure : c’est `ClockState.originDeg`, calculé par `ClockCalculator.handOriginDeg(for:effectiveStyle:tau:)`.
- Partout ailleurs, `switching` est ignoré par `ClockInput.init(…dial:layout:)`, et le sélecteur de « Zero position » ne le propose pas (`zeroChoices` dans `AppearanceSettings`).
- Au repli polaire, le latin retombe sur le solaire de 12 h : 12 en haut, comme d’habitude.
- Le zéro « switching » est piloté par `ClockState.isDaytime`, qui reste purement géométrique (Soleil au-dessus ou au-dessous de l’horizon). La phase latine jour/nuit, qui décide de l’anneau, est une notion distincte (voir « L’anneau du ciel »).
- Tests : `SwitchingZeroTests`.

### Ce que produit le calcul

`ClockState` est l’unique source de vérité pour le dessin et pour les textes. Retenir surtout :

- `effectiveStyle` : le style réellement affiché. Aux latitudes sans lever ou coucher, le latin retombe sur `.solar`, et la mise en page (12 h ou 24 h) est conservée.
- `cycleHours`, `originDeg` : la mise en page effective, repli polaire compris.
- `hands: HandAngles` : `hourDeg` est nil quand il n’y a qu’une aiguille, dont l’angle est alors dans `minuteDeg` (latin, solaire de 24 h à une aiguille). Le dessin s’en sert pour savoir s’il y a une piste des minutes.
- `displayText` : la lecture numérique. Minuit s’écrit 24 sur un cadran de 24 h, mais la lecture reste 00:00.
- `latinHour`, `tau` : l’heure latine, avec son nom complet (`fullName`).
- `isDaytime` (géométrique), `currentZone`, `isLegalTime`.

### L’anneau du ciel

Le calcul des zones réelles du ciel (heures dorées, crépuscules civil, nautique, astronomique) est séparé des choix d’affichage. `SkyZones.zone(trueMin:latDeg:declRad:)` donne toujours la zone vraie : la nuit commence sous −18°, quel que soit le réglage de l’utilisateur. `SkyRingConfig` dit ce qu’on en montre, pour chaque type d’heure. La bande du ciel de 24 h (`SkyStripCalculator`) n’est pas concernée : elle reste complète.

```
SkyRingConfig { visibility: RingVisibility,   // .never | .nearTwilight | .always
                transitionDuration: RingTransitionDuration,  // durée de la transition : .off, 10, 20, 30, 60 min
                showsGoldenHour: Bool,
                upTo: TwilightLimit }         // .noTwilight, .civil, .nautical, .astronomical
```

`SkyRingConfig` est un type pur, `Codable`, copiable. Valeurs par défaut (`.standard`) : Near twilight, transition de 30 min, heure dorée affichée, crépuscule civil.

Le calcul se fait en trois temps, tous dans SolarCore :

- `SkyTransitions.transitions(latDeg:declRad:config:)` donne les zones de transition (`SkyTransition` : début et fin, en minutes solaires vraies) de la veille, du jour et du lendemain, fusionnées quand elles se touchent (nuit blanche, Soleil de minuit).
- `SkyRingOpacity` est une fonction pure : chaque transition apparaît en fondu pendant `transitionDuration` avant son début, reste à 1 jusqu’à sa fin, puis disparaît en fondu pendant `transitionDuration`. Si deux fenêtres se chevauchent, la plus opaque l’emporte.
- `SkyRingCalculator.frame(for:input:config:isExploring:)` calcule l’opacité d’abord ; l’anneau (360 échantillons) n’est calculé que s’il sera dessiné (`SkyRingFrame`, avec `fadedRing`). Le contenu vient de `SkyRingCalculator.ring(for:input:config:isExploring:)`, dans `SkyRingCalculator+Config.swift`.

Règles :

- **Never** : aucun arc.
- **Always** : l’anneau complet sur 24 h (cadrans de 24 h) ; sur les cadrans de 12 h, la fenêtre de 12 h qui convient (voir ci-dessous).
- **Near twilight** : en temps réel, seule la transition en cours est affichée (voir les décisions de conception du §8) ; le reste du temps, l’anneau est invisible.
- **Exploration** : l’anneau est toujours pleinement visible, quelle que soit la visibilité choisie.
- **Solaire légal de 12 h** : matin ou soir selon l’heure affichée.
- **Latin de 12 h** : l’anneau montre toute la phase en cours. Le jour (du lever au coucher), ce sont les deux heures dorées ; la nuit (du coucher au lever), tous les crépuscules configurés jusqu’à `upTo`. En temps réel avec Near twilight, seule la transition en cours est montrée.

### Jour et nuit du cadran

`NightStart` (`sunriseSunset`, `civil`, `nautical`, `astronomical`) est le réglage « Night starts at » : l’altitude du Soleil sous laquelle la nuit commence (`thresholdDeg` : horizon, −6°, −12°, −18°). **Il n’agit ni sur l’anneau du ciel ni sur `ClockState.isDaytime`.**

`DialPhase` (`day` ou `night`) est la version du cadran à afficher. `DialPhase.resolve(state:input:startsAt:)` rend la phase d’un instant :

- pour le latin (et dès que le réglage vaut `sunriseSunset`), la phase suit toujours `ClockState.isDaytime`, donc le lever et le coucher du Soleil ;
- pour les autres types d’heure, le jour dure tant que l’altitude du Soleil est au moins égale au seuil de `NightStart`.

`TimeType.allowsNightStartChoice` vaut faux pour le latin. La valeur enregistrée reste conservée, mais le calcul l’ignore.

Tests : `SkyRingTests`, `SkyRingConfigRingTests`, `SwitchingZeroTests`, `DialPhaseTests`.

## 4. Les slots et les préférences

Toutes les préférences sont dans `UserDefaults`. Les clés sont dans `ClockPreferences.swift` (`PrefKey`) et `DisplayPreferences.swift` (`DisplayKey`).

### Le slot

Un **slot** (`ClockSlot`, dans SolarCore) est ce qu’on voit à l’écran au repos et ce qu’un balayage change. Il porte :

- `id` : identifiant opaque et stable (`slot01` à `slot04` au départ, puis `slot05`, etc.). Il ne dit rien du type d’heure, ne se réutilise jamais et termine les clés de réglages ;
- `name` : nil pour le nom localisé par défaut du type d’heure, sinon le nom saisi (`ClockSlot.displayTitle`, dans `ClockSlot+Title.swift`) ;
- `timeType`, `isActive` ;
- `designID`, `handsID`, `variantID`, `place` : prévus par le modèle, stockés et copiés avec le slot, mais pas encore lus par le dessin ni par l’écran.

`ClockSlotList` est la liste ordonnée, une valeur pure : au moins un slot actif, `add`, `duplicate`, `remove`, `move`, `setActive`, `rename`, `next(after:)` et `previous(before:)` (qui sautent les slots inactifs et acceptent un identifiant inconnu). `ClockSlotList.initial()` crée quatre slots : `slot01` (solaire vrai), `slot02` (solaire moyen), `slot03` (latin), `slot04` (légal). La liste s’encode en JSON, avec un numéro de schéma.

`ClockSlotStore` (app, `@MainActor`, `@Observable`) garde la liste en mémoire. Elle est lue une seule fois dans `slots.list` au lancement, puis écrite d’un coup à chaque modification, avec l’identifiant du dernier slot affiché (`slots.current`). Une opération que la liste refuse ne change rien. Supprimer un slot efface ses réglages ; le dupliquer les copie. Si le slot affiché est supprimé ou désactivé, le suivant actif prend sa place. `ClockSlotStorage`, sans acteur, porte la lecture et l’écriture : la migration s’en sert aussi.

À l’écran, chaque fenêtre garde son slot dans un `@State` (voir §6) ; le magasin ne retient que le dernier slot affiché, pour le prochain lancement et les nouvelles fenêtres.

### Réglages d’un slot

Les réglages d’un slot sont enregistrés sous des clés `<base>.<identifiant du slot>`, par exemple `look.cycleHours.slot03`. `SlotSettingsKeys.entries` est la **seule liste** de ces bases, avec le type de chaque valeur (texte, entier ou booléen). Un `SlotSettingsSnapshot` est la copie brute des valeurs enregistrées d’un slot : `snapshot`, `apply` (qui remplace : les bases absentes sont effacées), `copy` et `remove` en découlent. Une base absente signifie « valeur par défaut ».

| Base de clé | Champ | Défaut |
| --- | --- | --- |
| `clock.handStyle` | `DialLook.handStyle` | `.dauphine` |
| `look.dialBackground` | `DialLook.dialBackground` | `.light` |
| `sky.dayNight` | `DialLook.dayNight` | `.symbol` |
| `look.cycleHours` | `DialLook.cycleHours` | `.twelve` |
| `look.zeroPosition` | `DialLook.zeroPosition` | `.bottom` |
| `look.twoHands` | `DialLook.twoHands` | faux |
| `ring.mode` | `ring.visibility` | `.nearTwilight` |
| `ring.margin` | `ring.transitionDuration` (nom historique de la clé) | 30 min |
| `ring.golden` | `ring.showsGoldenHour` | vrai |
| `ring.upTo` | `ring.upTo` | `.civil` |
| `night.startsAt` | `DialLook.nightStart` | `.sunriseSunset` |
| `display.options` | `DialDisplay` (voir ci-dessous) | selon le type d’heure du slot |

`DialLook.stored(for: ClockSlot, defaults:)` lit uniquement les clés du slot : **aucun repli** sur les anciennes clés (la migration les a copiées). Une valeur absente ou invalide donne la valeur par défaut. Le paramètre `defaults` (par défaut `UserDefaults.standard`) permet de tester avec des préférences isolées. `DialLook.layout(for:)` produit le `DialLayout` envoyé au calcul, en ne transmettant le zéro et les deux aiguilles que là où ils sont un choix (selon le type d’heure du slot).

`DialDisplay` (affichages autour du cadran) est un `OptionSet`, enregistré sous `display.options.<identifiant du slot>`. `DialDisplay.stored(for: ClockSlot, defaults:)` donne, à défaut de valeur, les réglages du premier lancement du type d’heure du slot (`firstLaunch(for:)`).

| Bit | Option | Sens |
| --- | --- | --- |
| 0 | `description` | Nom du slot |
| 1 | `readout` | Lecture numérique |
| 2 | `legalTime` | Heure légale en texte |
| 3 | `condition` | Condition du ciel |
| 4 | `place` | Nom du lieu |
| 5 | `skyStrip` | Bande du ciel de 24 h |
| 6 | `secondHand` | Trotteuse (cadran légal) |
| 7 | `dateHidden` | Bit **inversé** : absent = quantième affiché |
| 8 | `latinNameHidden` | Bit **inversé** : absent = nom de l’heure latine affiché |
| 9 | `weekday` | Jour de la semaine (fenêtre à gauche du quantième, ou texte sous le cadran latin) |

Règle : une option qui doit être activée par défaut pour les réglages déjà enregistrés prend un bit inversé. Les jeux anciens la montrent alors sans migration. Une option désactivée par défaut prend un bit normal.

### Réglages globaux

`look.blackBackground`, `display.keepAwake`, `slots.list`, `slots.current`.

### Clés de la version 1 et de l’ancien schéma

Elles sont conservées, jamais effacées, et ne sont plus écrites :

- le schéma « par type d’heure » : `<base>.<groupe>`, où le groupe est `TimeType.settingsGroup`, et les clés globales sans suffixe (`look.cycleHours`, etc.). `DialLook.stored(for: TimeType)`, `DialDisplay.stored(for: TimeType)` et `DialLook.key(_:for: TimeType)` les lisent encore, pour les migrations seulement ;
- `clock.dial` (dernier type d’heure affiché) et `dials.disabled` (types d’heure désactivés, séparés par des virgules), exposées par `LegacyDialMigration.displayedKey` et `disabledKey` ;
- `sky.ringMode`, `sky.showGoldenHour`, `sky.night` (l’ancien « Night begins at », devenu « Up to »).

### Migrations

Trois migrations s’exécutent une fois, au lancement, dans `HorlogeSolaireApp.init`, chacune avec son drapeau, **dans cet ordre**. Le magasin de slots n’est créé qu’après. Aucune migration ne supprime d’ancienne clé : on peut revenir en arrière.

1. `LegacyDialMigration.run()` (drapeau `migration.latinDialsMerged`) fusionne les quatre anciens cadrans latins en `TimeType.latin`, en reprenant le cadran affiché, la position du zéro et l’état désactivé. `LegacyDial` (dans SolarCore) porte la logique pure.
2. `SkyZonesMigration.run(_:)` (drapeau `migration.skyZonesPerDial`) convertit les anciens réglages du ciel : `sky.ringMode` et `sky.showGoldenHour` donnent `ring.mode` et `ring.golden` ; `sky.night` donne `ring.upTo`. La transition vaut 30 min et le début de la nuit prend `sunriseSunset`. La correspondance est pure, dans SolarCore (`LegacySkySettings.migrate`).
3. `SlotsMigration.run(_:)` (drapeau `migration.clockSlots`, posé à la fin) forme la liste des slots et le slot affiché à partir de `dials.disabled` et `clock.dial` (`LegacySlotMigration.migrate`, pure, dans SolarCore), puis copie, pour chacun des quatre types d’heure, ses anciens réglages sous les clés de son slot (`SlotSettingsKeys.legacySnapshot(for:)`). Seuls les réglages réellement enregistrés sont copiés, sous leur valeur lisible ; les anciens affichages globaux deviennent des options explicites. Si une liste de slots existe déjà, elle l’emporte et rien n’est copié.

Le test `SlotLookTests.afterTheMigrationASlotReadsLikeItsOldTimeType` garantit que, après la migration, lire un slot donne exactement ce que donnait la lecture par type d’heure.

## 5. Le dessin

`DialView` est un `Canvas` sur un repère de 400 unités ; `DialPainter.draw` dessine, dans cet ordre : lunette et fond, teinte du jour, filets (12 h seulement, sauf `showsRulesOn24Hour`), anneau du ciel, séparateurs (mode « Differentiate Without Color »), graduations, chiffres, fenêtres du jour de la semaine et du quantième, symbole jour/nuit, aiguilles, pivot. La trotteuse est une vue séparée, au-dessus (`SecondHandView`).

Graduations par heure (`tickScale`) : 12 h, 5 (solaire) ou 10 (latin) ; 24 h, 6 (solaire) ou 4 (latin) ; 24 h à deux aiguilles, une piste de 60 minutes avec un repère toutes les 5 minutes (la petite aiguille se lit sur les chiffres). Ces échelles dépendent aujourd’hui du type d’heure ; avec les designs de la version 2, elles relèveront du design.

`TickMetrics` rassemble les épaisseurs et les chiffres agrandis. `NumeralEmphasis` décide quels chiffres d’un solaire de 24 h sont agrandis (`none`, `everyThreeHours`, `evenHours`). Par défaut : toutes les trois heures à une aiguille, aucune emphase à deux aiguilles. Les valeurs se règlent avec les aperçus de `DialView+Previews24.swift`. Pour l’instant, `TickMetrics.standard` est la seule valeur transmise.

Les couleurs viennent de `DialTheme.resolve(background:dayNight:isDaytime:)` ; `Palette` donne les teintes de base ; `Color+OKLCH` les conversions.

## 6. L’écran principal

`ClockScreen` est le cœur de l’app. Un `TimelineView` le recalcule chaque seconde (`content(at:)`) : instant à afficher (heure réelle, ou date et heure explorées), `ClockInput`, `ClockState`, anneau (avec son opacité), bande, détails, condition du ciel, fenêtres du quantième, puis assemblage de l’écran.

La colonne de l’horloge, de haut en bas : nom du slot, cadran, nom de l’heure latine et lecture numérique, heure légale, ligne de date (cadran latin), condition du ciel, bande du ciel, lieu, ligne d’exploration, boutons de retour.

Settings → Look → Additional information (`DisplaySettings`) suit cet ordre. Pour le cadran latin : Dial name, Latin hour name, Time readout, Legal time, Date, puis la suite. Pour les autres cadrans, la date est dans le cadran : Date et Weekday suivent directement le nom du cadran (et Second hand sur le cadran légal).

Settings → Look comporte quatre sections ouvrables : Dial (Hours, Zero position, Number of hands, Hands style, Dial background), Day and night (l’indicateur jour/nuit et « Night starts at », premier choix : Sunset), Sky ring (Show ring, Transition duration, Up to, Golden hour : l’interrupteur de l’heure dorée est placé avec les crépuscules, pour grouper tout ce qui touche à l’anneau) et Additional information. Fermée, une section rappelle sa valeur à droite de son titre (`PanelSectionLabel`).

Autres points :

- **Lieux** : `PlaceStore` garde trois mémoires, dont le lieu de référence (Main location). Le lieu exploré (`exploration`) et la date fixée (`timeExploration`) sont temporaires et jamais enregistrés.
- **Panneaux** : Details et Settings (`SidePanel`), à côté de l’horloge en écran large, dessous en écran étroit. Onglets de Settings (`SettingsTab`) : Look (`appearance`, le slot affiché), Explore (lieu et temps explorés, temporaires), Slots (liste des slots actifs et gestion) et Settings (réglages de toute l’app). `SettingsTab.panelsNeededHeight` estime la hauteur nécessaire pour décider d’afficher Details en plus de Settings pendant une exploration (valeurs provisoires). Look reçoit le slot affiché par sa fenêtre. Les sections ouvrables de Look et d’Explore (`PanelDisclosureStyle`) mémorisent leur état par fenêtre (`@SceneStorage`) ; une section fermée garde son contenu monté, à hauteur nulle, invisible, désactivé et masqué à VoiceOver : une saisie en cours (lieu, date) n’est pas perdue.
- **Mise à jour** : tout changement de `UserDefaults` déclenche `reloadOptions()`, qui relit `DialDisplay` et `DialLook` du slot affiché (en mémoire, sans relire la liste) et passe à un autre slot si celui qui est affiché vient d’être désactivé ou supprimé : le suivant actif s’il existe encore, sinon le successeur que le magasin a choisi (`ClockSlotStore.currentSlot`).
- **Retournement** : quand l’origine de l’échelle change alors que le type d’heure reste le même (lever et coucher en « switching », ou changement de « Zero position » ou de « Hours »), `ClockScreen` baisse l’opacité du cadran (`dialOpacity`, repéré par `DialFlip`) puis la ramène à 1 en 1.2 s (0,3 s avec Reduce Motion). Ce n’est pas un vrai fondu enchaîné entre deux états : il aurait fallu dessiner deux cadrans, pour un événement qui n’arrive que deux fois par jour.
- **Navigation** : balayage, flèches, touches du clavier et menus (`ClockCommands`) convergent vers `go(_:)`, qui demande à `ClockSlotList` le slot actif suivant ou précédent (`next(after:)`, `previous(before:)`). La liste des slots actifs de l’onglet Slots passe par `showFromList(_:)`, atteinte par la valeur d’environnement `showSlot` (`ShowSlotAction`). Les deux affichent le slot par `show(_:)`, qui change dans la même mise à jour le slot, `options` et `look` : sinon le cadran entrant serait dessiné un instant avec l’apparence du cadran sortant. Chaque changement est mémorisé par `ClockSlotStore.select`.
- **Fenêtres** : chaque fenêtre garde son slot dans un `@State` ; `ContentView` donne à une nouvelle fenêtre le dernier slot affiché. Les migrations ne sont plus lancées par l’écran, mais par `HorlogeSolaireApp`.
- **Accessibilité** : le cadran est un seul élément VoiceOver (nom, heure, nom de l’heure latine) avec les actions Next Dial et Previous Dial ; les contrôles restent affichés avec VoiceOver et Switch Control ; Reduce Motion remplace le glissement par un fondu ; le texte suit Dynamic Type jusqu’à `accessibility1`.
- **Captures** : `ScreenshotClock.apply(_:)` fige l’instant pour les captures.

## 7. Conventions de travail

- Petites étapes testables, une à la fois ; code complet d’un fichier dès que plus de trois modifications y sont nécessaires.
- Commit à la fin d’un chantier, pas à chaque étape.
- Commentaires et noms de variables en français quand c’est un commentaire ; identifiants en anglais.
- Chaînes d’interface en anglais, traduites dans le catalogue ; apostrophes courbes dans les textes français. Les traductions sont adaptées au contexte, pas littérales.
- Quand un même mot anglais demande deux traductions (genre, sens), on utilise des clés symboliques, avec l’anglais et le français saisis dans le catalogue : par exemple `ring.transition.none` (« Aucune », durée) et `ring.upTo.none` (« Aucun », crépuscule). Le catalogue identifie un texte par son anglais : sans clé distincte, une seule traduction est possible.
- Toute évolution fonctionnelle ou esthétique est jugée sur : ergonomie et élégance, originalité et pertinence, respect des Human Interface Guidelines, règles de l’art, économie des ressources (mémoire, CPU).
- Un renommage d’identifiant ne change jamais une `rawValue` : ce sont elles qui forment les clés de préférences et les noms des instantanés.

### Ajouter une option par slot

1. Une clé dans `PrefKey` (apparence) ou un bit dans `DialDisplay` (affichage) ; bit inversé si l’option doit être active par défaut.
2. **Une entrée dans `SlotSettingsKeys.entries`**, avec le type de la valeur enregistrée. Sans elle, la duplication, la suppression et la migration des slots oublieraient l’option. `SlotSettingsKeysTests` échoue tant que son jeu d’exemple (`sample`) ne couvre pas toutes les bases.
3. Le champ dans `DialLook` (et `stored(for: ClockSlot, defaults:)`), ou la propriété dans `ClockScreen`. `lookHasExactlyTheFieldsTheInventoryKnows` compte les champs de `DialLook` et échoue si l’inventaire n’a pas suivi. Les lecteurs par type d’heure (`stored(for: TimeType)`) ne servent qu’à la migration depuis la version 1 : ils n’ont pas à connaître la nouvelle option.
4. La ligne dans `SettingsPanel` ou `AppearanceSettings`, avec ses conditions d’affichage, à la place qui reflète l’ordre de la colonne de l’horloge. Chaque vue d’un onglet reçoit le slot ; donner à chacune un `.id(...)` **distinct** (par exemple `"look.\(slot.id)"` et `"display.\(slot.id)"`), car deux vues alternatives avec le même identifiant ne se remplacent pas correctement sur macOS.
5. La chaîne dans le catalogue, en anglais et en français (clé symbolique si le mot est ambigu).
6. La mention dans `docs/` et dans `README.md`.
7. Un test dans SolarCore si la règle est pure.

### Ajouter un type d’heure

1. Un cas dans `TimeType` (l’ordre des cas fixe l’ordre de la liste initiale), avec ses propriétés.
2. `TimeType.defaultTitle` (texte localisé, dans `ClockSlot+Title.swift`).
3. Les réglages de premier lancement dans `DialDisplay.firstLaunch(for:)`.
4. Un nouveau type n’apparaît pas tout seul chez les utilisateurs existants : il faut créer un slot de ce type (`ClockSlotStore.add(timeType:name:)`). La migration depuis la version 1 ne le concerne pas.

### Ajouter un slot ou en retirer

Passer par `ClockSlotStore` (`add`, `duplicate`, `remove`, `move`, `setActive`, `rename`) : il persiste la liste et gère les réglages du slot et le slot affiché. L’interface est décrite dans la sous-section suivante.

### Gérer les slots dans l’interface

L’onglet Slots (`SlotsSettings`) montre la liste des slots actifs (`ActiveSlotsList`), dans l’ordre du balayage ; un tap affiche le slot dans la fenêtre, sans fermer le panneau. Le bouton « Manage slots… » ouvre `SlotsSheet`, qui sert uniquement à gérer : la sheet n’est pas un outil de navigation, ce qui laisse la place au glisser-déposer plus tard sans geste ambigu.

- **Nom** : le nom d’un slot est un texte libre, dont l’utilisateur garde la cohérence. L’éditeur (« Rename… ») s’ouvre dans la ligne, avec un mémento « About this slot » (type d’heure, lieu) et un bouton « Use as name » qui remplit le champ avec « type · lieu » (le lieu est raccourci par « … » au-delà de 40 caractères). Un nom vide redonne le nom par défaut du type d’heure.
- **Ajout** : « New » propose les quatre types d’heure. **Duplication** : la copie suit l’original, nommée « <nom> copy ». Dans les deux cas, l’éditeur de nom s’ouvre aussitôt.
- **Suppression** : après confirmation ; refusée pour le dernier slot et pour le seul slot actif (le menu grise l’action).
- **Ordre** : « Move up » et « Move down », grisés aux extrémités ; VoiceOver annonce la nouvelle position.
- **Plafond** : 20 slots (`ClockSlotList.maxCount`) ; « New » et « Duplicate » se grisent.
- Le présentateur de la sheet n’observe pas le magasin : seule `ActiveSlotsList` (et la sheet elle-même) lit la liste.


### Pièges SwiftUI et macOS

- **`List` dans une sheet de macOS** : le premier clic sur un `Toggle` était perdu (« Cycle detected through attribute », tableau AppKit sous-jacent). La sheet des slots utilise donc un `ScrollView` avec une `VStack`, ce qui convient pour 20 lignes au plus. Conséquence : `onMove` (propre à `List`) n’est pas disponible ; l’ordre se règle par « Move up » et « Move down », plus accessibles de toute façon.
- **Changement de slot animé** : tout ce qui dépend du slot (`slot`, `options`, `look`) change dans la même mise à jour (`ClockScreen.show(_:)`). Sinon la vue entrante est dessinée un instant avec les réglages du slot sortant.
- **Valeur d’environnement qui porte une fermeture** : `ClockScreen` est recalculé chaque seconde par son `TimelineView` et recrée la fermeture. La valeur doit se déclarer égale à elle-même (`ShowSlotAction`), sinon toutes les vues qui la lisent sont recalculées chaque seconde.
- **Section repliable** : le contenu replié reste monté, à hauteur nulle (`PanelDisclosureStyle`) ; un `if` le détruirait avec ses saisies provisoires.
- **Aides VoiceOver** : un verbe à la troisième personne du singulier, sans l’impératif, qui finit par un point (« Displays this slot. »).

### Tests

- **SolarCore** : `cd SolarCore && swift test`.
- **App** : cible `HorlogeSolaireTests` (Swift Testing, hébergée dans l’app), schéma partagé `HorlogeSolaire`. ⌘U sur My Mac, puis sur le simulateur iOS de référence, ou `xcodebuild test -scheme HorlogeSolaire -destination 'platform=macOS'`. Il n’y a pas d’intégration continue : on lance les tests avant un commit qui touche aux réglages ou au dessin.
- **Préférences** : chaque test utilise un `UserDefaults(suiteName:)` unique, supprimé à la fin ; les vrais réglages ne sont jamais touchés.
- **Slots** : `ClockSlotListTests`, `ClockSlotTests` et `LegacySlotMigrationTests` (SolarCore) ; `SlotSettingsKeysTests`, `SlotLookTests`, `ClockSlotStoreTests` et `SlotsMigrationTests` (app). Chacun utilise des `UserDefaults` isolés.
- **Instantanés** : `DialSnapshot.render(dial:layout:instant:…)` rend un `DialView` avec `ImageRenderer`, à l’instant fixe du 21 juin 2026, 10:09:36 (heure légale de Zurich, coordonnées de Lausanne), à 240 pt et à l’échelle 2. Seul le cadran légal lit 10:09:36 ; les cadrans solaires lisent leur propre heure. Les références sont dans `HorlogeSolaireTests/Snapshots/<nom>-<plateforme>.png` et lues dans le bundle de tests. L’app étant sandboxée, un candidat est écrit dans le dossier temporaire du conteneur : on le copie à la main après contrôle visuel. Tolérance : 6/255 par canal et 0,2 % de pixels. Les références macOS sont enregistrées sur macOS 27.2.1 ; les références iOS, sur un simulateur fixe (pas un appareil réel : l’échelle et la taille d’écran changeraient le rendu). On ne les régénère qu’après un changement de dessin voulu, car chaque régénération alourdit l’historique Git.
- **Fragilité connue** : la police serif du système (chiffres) et `DialDateText` (qui suit `Calendar.current`, donc la langue du système) rendent certains éléments dépendants de la machine. Les instantanés n’affichent donc pas le jour de la semaine.

## 8. Décisions de conception

- **Une mise en page, pas un type d’heure de plus.** Le 24 h est un réglage de chaque type d’heure.
- **Sobriété.** Aucune emphase des chiffres sur les cadrans de 24 h à deux aiguilles (largeur des repères de 12 h : 4). Les cadrans de 24 h à une aiguille agrandissent un peu les chiffres toutes les trois heures.
- **Minuit.** Il s’écrit 24 sur le cadran, mais la lecture numérique reste 00:00.
- **Zéro choisi seulement là où il a un sens.** Latin de 12 h et solaires de 24 h ; ailleurs, il est imposé.
- **Latin.** Une seule aiguille (l’index). En 24 h : lever à gauche, midi en haut, deux séries de chiffres romains. Le nom de l’heure (serif italique) et la lecture numérique sont deux réglages indépendants : quand les deux sont affichés, le nom passe au-dessus.
- **Une seule aiguille : seulement pour le latin.** Tous les autres types d’heure peuvent se lire avec une ou deux aiguilles, sur un cadran de 12 h ou de 24 h. Les restrictions actuelles (un solaire de 12 h a toujours deux aiguilles) sont celles du dessin de la version 1 et seront levées par les designs.
- **« Switching » est facultatif.** Le défaut du latin de 12 h reste « Bottom ». Le saut de 180° tombe sur un événement qui a un sens (lever, coucher) ; on l’adoucit par un fondu, sans le masquer.
- **Anneau du ciel : calcul et affichage séparés.** SolarCore calcule les zones réelles ; les choix d’affichage (visibilité, heure dorée, limite des crépuscules, transition) sont des préférences par type d’heure. Le latin de 12 h montre toute la phase en cours, ce qui évite à la fois la superposition des arcs d’avant et d’après le lever et un anneau à moitié vide.
- **Near twilight, en temps réel.** Seule la transition en cours est affichée et animée. Sur un cadran de 24 h, au lever, on ne voit pas l’arc du coucher, et réciproquement. En exploration, l’anneau est toujours complet, pour que l’on comprenne le ciel de la date choisie.
- **Near twilight, sur le latin.** Le réglage s’applique comme pour les autres cadrans.
- **« Night starts at » n’existe pas pour le latin.** Le réglage n’apparaît pas dans l’interface. La bascule jour/nuit se fait toujours au lever et au coucher du Soleil. La valeur enregistrée pour ce type d’heure reste conservée (elle servira si le type d’heure d’un slot change), mais le code l’**ignore** (`DialPhase.resolve`), il ne se contente pas de la masquer. Un test le garantit (voir §10).
- **« Night starts at » ne touche pas l’anneau.** Il règle seulement l’indicateur jour/nuit et la version du cadran à afficher (`DialPhase`). Les zones de l’anneau restent celles du ciel réel.
- **Date.** Fenêtre à 3 h sur les cadrans solaires et légal (elle remplace le chiffre qui s’y trouve en 24 h) ; texte sous le cadran latin, juste sous l’heure légale, toujours avec le jour de la semaine complet.
- **Abréviation du jour.** Trois lettres exactement, sans point, en majuscules dans la fenêtre.
- **Additional information.** Cette section de Look propose les réglages dans l’ordre où ils apparaissent à l’écran, de haut en bas ; l’ordre du cadran latin diffère donc de celui des autres cadrans.
- **« Keep screen on »** est un réglage de l’app entière : il est dans l’onglet Settings (`AppSettings`).
- **Économie de ressources.** L’opacité de l’anneau se calcule avant l’anneau lui-même : l’échantillonnage de 360 points n’a lieu que si l’anneau est visible.

- **Slots à identifiants opaques.** L’identifiant d’un slot (`slot01`, `slot02`…) ne contient ni le type d’heure ni la position, et n’est jamais réutilisé : changer le type d’heure d’un slot ne déplace aucune clé. Le prochain identifiant se calcule dans la liste.
- **Le nom est un champ du slot.** `name` nil donne le nom localisé du type d’heure ; un nom saisi le remplace. C’est un texte libre : l’app n’y affiche aucune information qu’elle garantirait vraie, et la cohérence avec le type d’heure et le lieu est l’affaire de l’utilisateur. Pour l’y aider, l’éditeur rappelle l’état du slot et offre « Use as name » (voir « Gérer les slots dans l’interface »).
- **Aucun repli par slot.** Un slot ne lit que ses clés. La reprise des anciens réglages se fait une fois, à la migration, qui copie des valeurs lisibles : un réglage jamais enregistré reste absent et prend sa valeur par défaut.
- **Migrations réversibles.** Aucune ancienne clé n’est supprimée ; une liste de slots déjà enregistrée l’emporte sur la migration ; le drapeau est posé à la fin, pour qu’une interruption la relance.
- **Un slot par fenêtre.** Chaque fenêtre garde le sien ; le magasin ne retient que le dernier slot affiché. Les panneaux modifient le slot de leur fenêtre.
- **Magasin en mémoire.** La liste n’est lue qu’au lancement. Le calcul de chaque seconde ne relit ni la liste ni `dials.disabled` (l’ancien `EnabledDials.enabledCount` relisait les préférences à chaque tick).
- **Vocabulaire de l’interface.** « Slot » désigne ce qui est affiché (voir le §11). « Next Dial » et « Previous Dial » gardent leur nom pour l’instant et seront révisés (voir le §9).
- **Settings en quatre onglets.** Look règle l’affichage du slot, Explore le lieu et le temps explorés (temporaires), Slots la liste, Settings toute l’app. Les sections de Look et d’Explore s’ouvrent et se ferment ; fermée, une section rappelle sa valeur ou signale une exploration active. L’état de chaque section est mémorisé par fenêtre.
- **Navigation et gestion séparées.** La liste des slots actifs, dans l’onglet Slots, sert à passer d’un slot à l’autre, avec l’effet visible à côté de l’horloge. La sheet « Manage slots… » ne sert qu’à gérer : un tap n’y a pas de sens de navigation, ce qui laisse la place à un glisser-déposer sans geste ambigu.
- **Création et suppression.** L’éditeur de nom s’ouvre aussitôt après un ajout ou une duplication, pour qu’aucun slot ne reste indiscernable d’un autre ; la copie s’appelle « <nom> copy ». La suppression demande une confirmation, car elle efface aussi les réglages du slot ; elle est refusée pour le dernier slot et pour le seul slot actif.
- **Lieu : pas d’accès réseau pour le fuseau.** « My location » prend le fuseau de l’appareil et « Find nearby city » s’appuie sur la table de villes embarquée ; il n’y a pas de géocodage inverse, pour économiser le réseau. Un écart entre la position et le fuseau de l’appareil (cas du simulateur) n’est pas traité.

## 9. Points à nettoyer

Relevés à la lecture du code, sans conséquence fonctionnelle.

- `DialView.swift` : deux surcharges sans thème semblent inutilisées, `drawFace(_:)` et `drawSymbol(_:isDay:)`.
- En-têtes de fichier erronés ou dupliqués : `SkyTransition.swift` (l’en-tête dit `SkyTransitions.swift`), `LegacySkyValues.swift` (l’en-tête dit `LegacySkySettings.swift`), `RingVisibility.swift` (l’en-tête dit `SkyRingConfig.swift`, et le fichier contient `RingVisibility`, `RingTransitionDuration` et `SkyRingConfig`). À vérifier : `LegacyDial.swift`, `SwitchingZeroTests.swift`.
- Organisation de SolarCore : `SkyRingConfig`, `TwilightLimit`, `SkyTransition` et `SkyRingCalculator+Config` sont à la racine de `Sources/SolarCore`, alors que `Model` et `Calculation` existent. Les ranger.
- Commentaires périmés : `ClockInput.init(…dial:layout:)` (« le cadran d’origine »). `TimeType.settingsGroup` a un `switch` dont les deux branches renvoient la valeur brute (`latin` vaut `"latin"`) : le simplifier.
- `TimeType.swift` contient trois extensions de nature différente (entrée du calcul, zéro, aiguilles) : à répartir.
- `PrefDefault` (« futurs réglages ») : commentaire à reformuler.
- `ScreenshotClock` : à retirer ou à garder derrière un drapeau de compilation avant la publication.
- Anciens lecteurs « par type d’heure » : `DialLook.stored(for: TimeType)`, `DialLook.key(_:for: TimeType)`, `DialDisplay.stored(for: TimeType)`, `DialDisplay.key(for: TimeType)` et `TimeType.settingsGroup` ne servent plus qu’aux migrations (`SlotSettingsKeys.legacySnapshot`, `SkyZonesMigration`, `LegacyDialMigration`) et à leurs tests. À retirer le jour où l’on abandonnera la reprise des réglages de la version 1.
- `ContentView` observe le magasin (`store.currentSlot`) : à chaque balayage, il recrée `ClockScreen(initialSlot:)`, ce qui relit une fois les réglages du slot, sans effet visible. Une copie non observée du dernier slot affiché l’éviterait, si on le juge utile.
- Vocabulaire « dial » encore employé pour un slot ou un type d’heure : `ClockScreen.dial`, `DialControls`, `ClockCommands` (menu « Dial », « Next Dial »), les actions VoiceOver « Next Dial » et « Previous Dial » de `DialArea`, `ClockInput.init(…dial:layout:)`, `LegacyDialMigration`, et la ligne « Dial: » en tête de Look. À traiter avec la révision du vocabulaire de l’interface.

## 10. Pour la suite

- **Performance.** Chaque seconde, `ClockScreen` recalcule état, anneau, bande et détails ; il ne relit plus ni la liste des slots ni `dials.disabled` (le magasin est en mémoire). Chaque changement de `UserDefaults` relit les réglages du slot affiché (`reloadOptions()`). Les mesures sont à faire dans leur propre chantier.
- **Tests.** SolarCore est bien couvert (y compris le zéro « switching », l’anneau, `DialPhase` et les slots : `ClockSlotTests`, `ClockSlotListTests`, `LegacySlotMigrationTests`). L’app a une cible de tests, `HorlogeSolaireTests`, qui couvre les trois migrations, l’inventaire et la copie des réglages d’un slot, `DialLook` et `DialDisplay` par slot, le magasin de slots et des instantanés (macOS et iOS). Le test qui garantit que « Night starts at » est ignoré pour le latin existe (`SlotLookTests`, avec `DialPhaseTests` dans SolarCore). Reste à couvrir : `DialDateText` (paramètre `calendar`) et l’interface, c’est-à-dire l’écran et les panneaux, qui n’ont aucun test automatique : on les vérifie à la main (balayage, panneaux, plusieurs fenêtres, iOS).
- **Intégration continue.** Aucune pour l’instant. Un essai sur le runner `xcode-27` (branche `v2`, 24 décembre 2026) n’a jamais démarré : le job est resté en file d’attente. Le seul workflow du dépôt reste la publication de la documentation (`mk-docs-pages.yml`). À reprendre si le dépôt reçoit des contributions externes.
- **Évolutions notées.** Page de préférences de design pour `TickMetrics`, valeur définitive de `fiveMinuteWidth`, réglage des hauteurs de `panelsNeededHeight`. Idée en réserve : une courte légende sous « Zero position » quand « Switching » est choisi, puisque l’étiquette seule n’explique pas son effet.
- **Version 2.** Le slot comme unité de travail est en place : modèle, liste, magasin, persistance par slot, migration, écran, panneaux et interface de gestion (liste des slots actifs ; sheet pour activer, renommer, réordonner, ajouter, dupliquer et supprimer). Restent : la section Time de Look (changer le type d’heure d’un slot), Settings > Main location, les préréglages, les designs, jeux d’aiguilles et variantes (`designID`, `handsID` et `variantID` sont stockés mais ignorés par le dessin) et le lieu propre à un slot (`place`). Les widgets sont envisagés pour la version 3.

## 11. Lexique

Ce lexique fixe le vocabulaire de la version 2. La colonne « État » dit ce qui existe dans le code de `v2` et ce qui reste à faire. En cas de conflit entre ce lexique et d’anciens commentaires, le lexique prévaut.

| Terme (UI, anglais) | Terme français | Sens | État |
| --- | --- | --- | --- |
| **Dial** | Cadran | L’objet qu’on lit, comme une montre ou une horloge réelle, indépendant de l’heure qu’il affiche : un design (avec sa variante), un jeu d’aiguilles, un nombre d’aiguilles, 12 h ou 24 h et, en 24 h, la position du zéro. Le terme est aujourd’hui encore employé pour un `TimeType`. | Sens cible ; non séparé dans le code |
| **Time type** | Type d’heure | Ce que le cadran affiche : `TimeType` (`trueSolar`, `meanSolar`, `latin`, `legal`). Il combine deux axes : le système d’heures (normales ou latines) et l’échelle de temps (solaire vraie, solaire moyenne, légale). | Existe (`TimeType`) |
| **Slot** | Slot (emplacement) | Une entrée de la liste que l’on parcourt : un cadran, un type d’heure, l’anneau du ciel, le début de la nuit, les indications, un nom facultatif (texte libre de l’utilisateur) et un lieu facultatif. Le mot « slot » désigne tout ce qui est affiché : le cadran et ses indications complémentaires. | Existe (modèle, liste, magasin, migration, écran, panneaux et interface de gestion) |
| **Home location** | Domicile | Le lieu de référence : celui que l’horloge affiche en temps réel hors exploration, et celui que suit un slot sans lieu propre. Identifiant du code : `PlaceRegister.main` (`PlaceMemory.main`). Ce nom remplace « Main location », plus éloigné du vocabulaire d’Apple (Plans, Météo, Maison). | Existe ; section Settings à venir |
| **Design** | Design | Le dessin choisi dans le catalogue (`designID`). Facultativement bitmap ou dessiné ; il déclare les mises en page qu’il supporte (12 h ou 24 h, nombre d’aiguilles, positions du zéro). | `designID` stocké dans le slot ; ignoré par le dessin |
| **Hands** | Aiguilles | Le jeu d’aiguilles (`handsID`, `nil` = jeu par défaut du design). À distinguer du nombre d’aiguilles (une ou deux), qui relève de la mise en page du cadran. Remplacera `HandStyle` (`clock.handStyle`). | `handsID` stocké dans le slot ; ignoré par le dessin (`HandStyle` reste en usage) |
| **Variant** | Variante | Le jeu de couleurs de jour d’un design (`variantID`). | `variantID` stocké dans le slot ; ignoré par le dessin |
| **Night variant** | Variante nuit | La contrepartie facultative de la variante pour la nuit ; elle n’a pas d’identifiant propre. Elle s’affiche quand `DialPhase` vaut `night`. Règle de repli quand elle manque : à décider. | Phase : existe (`DialPhase`) ; variante : à venir |
| **Hours** | Heures (12 h ou 24 h) | Le réglage du nombre d’heures du tour de cadran : `CycleHours`, `DialLook.cycleHours`. À ne pas confondre avec les heures latines (*Latin hours*). | Existe |
| **Zero position** | Position du zéro | L’origine de l’échelle : `ZeroPosition`. | Existe |
| **Preset** | Préréglage | Une copie de réglages appliquée à la création d’un slot, sans lien durable. Elle mémorise tout sauf le nom et le lieu. | À venir |
| **Night starts at** | Début de la nuit | `NightStart` : l’instant où l’indicateur jour/nuit et la version du cadran passent à la nuit. N’agit ni sur l’anneau ni sur `ClockState.isDaytime`. Absent de l’interface et ignoré par le code pour le latin. | Existe |
| **Sky ring** | Anneau du ciel | L’anneau de zones colorées (heure dorée, crépuscules) autour du cadran : `SkyRingConfig`, `SkyRingCalculator`. | Existe |
| **Sky strip** | Bande du ciel | La bande de 24 h sous le cadran (`SkyStripCalculator`, `DialDisplay.skyStrip`). Toujours complète ; indépendante de l’anneau. | Existe |
| **Additional information** | Informations complémentaires | Les indications autour du cadran (nom du slot, lecture numérique, heure légale, date, condition du ciel, lieu, bande du ciel, trotteuse), réglées pour chaque slot : `DialDisplay`. Section de Look. | Existe |
| **Transition duration** | Durée de la transition | `RingTransitionDuration` : la durée du fondu d’apparition et de disparition de l’anneau en Near twilight (clé `ring.margin`). | Existe |

Le mot « slot » a aussi servi pour les trois mémoires de lieux (`PlaceMemory`) : le nom du test `PlaceMemorySlotsTests` en garde la trace. Dans ce document et dans le code récent, « slot » ne désigne que `ClockSlot`.

Règle de vocabulaire de l’interface : ce qui est affiché (le cadran et ses indications complémentaires) s’appelle un **slot**, jamais « clock » ni « horloge ». Seule l’exploration emploie ce mot, dans son sens propre (« Changing the time freezes the clock »). Le nom d’un slot n’est pas une information de l’app : c’est un texte libre, dont l’utilisateur garde la cohérence (voir « Gérer les slots dans l’interface »).

Mots de l’anneau : **Show ring** (`RingVisibility` : Never, Near twilight, Always), **Golden hour** (`showsGoldenHour`) et **Up to** (`TwilightLimit`, le crépuscule le plus sombre affiché).
