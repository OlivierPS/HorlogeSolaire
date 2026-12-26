# Architecture ⬩ Analog Solar Clock

Ce document décrit comment l’app est construite et pourquoi. Il sert de point de départ à chaque nouveau chantier, et de guide à qui lit le code pour la première fois. Il est à jour au 26 décembre 2026, après la refonte de l’anneau du ciel (`SkyRingConfig`).

Le code et ses commentaires sont en français ; les textes de l’interface sont en anglais, avec une traduction française dans le catalogue de chaînes.

## 1. Vue d’ensemble

L’app a deux couches.

- **`SolarCore`** : un paquet Swift sans aucun code d’interface. Il calcule tout (position du Soleil, heures, anneau du ciel, détails) à partir d’un lieu et d’un instant. Licence MIT, avec ses tests.
- **`HorlogeSolaire`** : l’app SwiftUI (macOS, iOS, iPadOS). Elle lit les préférences, appelle SolarCore et dessine.

Le flux d’une seconde d’horloge est le suivant.

```
instant + lieu (PlaceRecord) + préférences (UserDefaults)
  → ClockInput                          (SolarCore, Model)
  → ClockCalculator.state → ClockState  (SolarCore, Calculation)
  → SkyRingCalculator (avec SkyRingConfig), SkyStripCalculator,
    TimeDetailsCalculator, SkyConditionCalculator
  → DialView (Canvas) et textes de ClockScreen
```

## 2. Arborescence

| Chemin | Rôle |
| --- | --- |
| `SolarCore/Sources/SolarCore/Calculation` | Éphéméride, heures, heures latines, anneau, bande, détails |
| `SolarCore/Sources/SolarCore/Model` | Types : `ClockInput`, `ClockState`, `DialKind`, `DialLayout`, `PlaceRecord`, `SkyRing`, `SkyRingConfig`, `LatinHour` |
| `SolarCore/Sources/SolarCore/Time`, `Formatting`, `Color` | Fuseaux, formats, couleurs |
| `SolarCore/Tests/SolarCoreTests` | Tests unitaires, valeurs de référence (Meeus, six latitudes) |
| `HorlogeSolaire/Clock` | Écran principal, panneaux, lieux, exploration |
| `HorlogeSolaire/Dial` | Dessin du cadran (`DialView`), aiguilles, trotteuse, graduations |
| `HorlogeSolaire/Settings` | Préférences : clés, apparence par cadran, affichages, cadrans actifs, migrations |
| `HorlogeSolaire/Theme` | `Palette`, `DialTheme`, couleurs OKLCH |
| `Tools/make_cities.py` | Fabrique le JSON des villes (GeoNames) |
| `Scripts/screenshot-prep.sh` | Préparation des captures |
| `docs/` | Guide de l’utilisateur (MkDocs, publié sur GitHub Pages) |

## 3. Le modèle des cadrans

### Quatre cadrans, deux mises en page

`DialKind` compte quatre cas, dans l’ordre de défilement : `trueSolar`, `meanSolar`, `latin`, `legal`. Un cadran se déduit de trois propriétés : `style` (`.solar` ou `.latinIndex`), `solarMode` (`.trueTime` ou `.meanTime`) et `usesLegalTime`.

Le passage de 12 h à 24 h n’est **pas** un cadran de plus : c’est une mise en page (`DialLayout`), choisie par cadran. Ce choix évite de doubler la liste des cadrans, et chaque cadran garde ses propres réglages.

```
DialLayout { cycleHours: .twelve | .twentyFour,
             zeroPosition: ZeroPosition?,   // nil = origine habituelle
             minuteHand: Bool }             // solaire 24 h : deux aiguilles
```

`ClockInput.init(…dial:layout:)` (dans `DialKind.swift`) traduit un cadran et sa mise en page en un `ClockInput` complet.

### Origine de l’échelle

`ZeroPosition` (`top`, `right`, `bottom`, `left`, `switching`) donne l’origine de l’échelle (angle 0° en haut, sens horaire). `ClockInput.resolvedZeroPosition` donne la valeur effective, et `ClockState.originDeg` l’angle effectif.

| Cadran | 12 h | 24 h |
| --- | --- | --- |
| Solaire et légal | 12 en haut | 00:00 en bas (midi en haut) ; au choix en haut ou en bas |
| Latin | Heure 0 en bas ; au choix en haut, en bas ou « switching » | Lever à gauche, midi en haut ; imposé |

`DialKind.allowsZeroPositionChoice(cycleHours:)` dit où ce choix est proposé : le latin de 12 h et les solaires de 24 h. `DialKind.allowsTwoHandsChoice(cycleHours:)` dit où le nombre d’aiguilles est un choix : les solaires de 24 h. Un solaire de 12 h a toujours deux aiguilles ; le latin n’a qu’un index.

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

Le calcul des zones réelles du ciel (heures dorées, crépuscules civil, nautique, astronomique) est séparé des choix d’affichage. SolarCore calcule toujours les zones vraies ; `SkyRingConfig` dit ce qu’on en montre, par cadran. La bande du ciel de 24 h (`SkyStripCalculator`) n’est pas concernée : elle reste complète.

```
SkyRingConfig { visibility: .never | .nearTwilight | .always,
                showsGoldenHour: Bool,
                upTo: TwilightLimit,   // .noTwilight, .civil, .nautical, .astronomical
                fade: RingFade }       // durée de la transition : .off, 10, 20, 30, 60 min
```

`SkyRingCalculator.ring(for:input:config:isExploring:)` produit un `SkyRing` : `zones` (360 cases) et `arcs`. Le code est dans `SkyRingCalculator+Config.swift`. Règles :

- **Never** : aucun arc.
- **Always** : l’anneau complet sur 24 h (cadrans de 24 h) ; sur les cadrans de 12 h, la fenêtre de 12 h qui convient (voir ci-dessous).
- **Near twilight** : en temps réel, seul l’arc proche de l’aiguille est montré, pendant la transition (la durée de `fade`) ; le reste du temps, l’anneau est vide.
- **Exploration** : l’anneau est toujours pleinement visible, quelle que soit la visibilité choisie.
- **Solaire légal de 12 h** : matin ou soir selon l’heure affichée.
- **Latin de 12 h** : l’anneau montre toute la phase en cours. Le jour (du lever au coucher), ce sont les deux heures dorées ; la nuit (du coucher au lever), tous les crépuscules configurés jusqu’à `upTo`. En temps réel avec Near twilight, seule la transition en cours est montrée.

La phase latine (jour ou nuit) ne se confond pas avec `ClockState.isDaytime` : celui-ci reste géométrique et ne fait que piloter le zéro « switching ».

Tests : `SkyRingTests`, `SkyRingConfigTests`, `SwitchingZeroTests`.

## 4. Les préférences

Toutes les préférences sont dans `UserDefaults`. Les clés sont dans `ClockPreferences.swift` (`PrefKey`) et `DisplayPreferences.swift` (`DisplayKey`).

### Réglages par cadran

`DialLook` (apparence) : style des aiguilles, fond du cadran, repère jour/nuit, `SkyRingConfig` (visibilité, heure dorée, limite des crépuscules, durée de la transition), `cycleHours`, `zeroPosition`, `twoHands`. La clé d’un réglage est de la forme `<base>.<cadran>`, par exemple `look.cycleHours.latin`. `DialLook.stored(for:)` lit d’abord la clé du cadran, puis l’ancienne clé globale (sans suffixe), puis la valeur par défaut : aucun réglage existant n’est perdu. `DialLook.layout(for:)` produit le `DialLayout` envoyé au calcul, en ne transmettant le zéro et les deux aiguilles que là où ils sont un choix.

`DialDisplay` (affichages autour du cadran) est un `OptionSet`, enregistré sous la clé `display.options.<cadran>`.

| Bit | Option | Sens |
| --- | --- | --- |
| 0 | `description` | Nom du cadran |
| 1 | `readout` | Lecture numérique |
| 2 | `legalTime` | Heure légale en texte |
| 3 | `condition` | Condition du ciel |
| 4 | `place` | Nom du lieu |
| 5 | `skyStrip` | Bande du ciel de 24 h |
| 6 | `secondHand` | Trotteuse (cadran légal) |
| 7 | `dateHidden` | Bit **inversé** : absent = quantième affiché |
| 8 | `latinNameHidden` | Bit **inversé** : absent = nom de l’heure latine affiché |
| 9 | `weekday` | Jour de la semaine (fenêtre à gauche du quantième ; ignoré sous le latin) |

Règle : une option qui doit être activée par défaut pour les réglages déjà enregistrés prend un bit inversé. Les jeux anciens la montrent alors sans migration. Une option désactivée par défaut prend un bit normal.

### Réglages globaux

`sky.night` (début de la nuit : coucher du Soleil, ou fin du crépuscule civil, nautique ou astronomique), `look.blackBackground`, `display.keepAwake`, `dials.disabled` (liste des cadrans désactivés, séparée par des virgules : un cadran ajouté plus tard est actif d’office, et au moins un cadran reste actif), `clock.dial` (dernier cadran affiché).

### Migrations

Deux migrations s’exécutent une fois, au lancement, chacune avec son drapeau.

- `LegacyDialMigration.run()` (drapeau `migration.latinDialsMerged`) fusionne les quatre anciens cadrans latins en `DialKind.latin`, en reprenant le cadran affiché, la position du zéro et l’état désactivé. `LegacyDial` (dans SolarCore) porte la logique pure, testable.
- La migration de l’anneau convertit les anciens réglages (mode de l’anneau et heure dorée) en préférences de `SkyRingConfig`, par cadran. Sa logique est pure, dans SolarCore, et testée ; l’app ne fait que lire et écrire `UserDefaults`.

## 5. Le dessin

`DialView` est un `Canvas` sur un repère de 400 unités ; `DialPainter.draw` dessine, dans cet ordre : lunette et fond, teinte du jour, filets (12 h seulement, sauf `showsRulesOn24Hour`), anneau du ciel, séparateurs (mode « Differentiate Without Color »), graduations, chiffres, fenêtres du jour de la semaine et du quantième, symbole jour/nuit, aiguilles, pivot. La trotteuse est une vue séparée, au-dessus (`SecondHandView`).

Graduations par heure (`tickScale`) : 12 h, 5 (solaire) ou 10 (latin) ; 24 h, 6 (solaire) ou 4 (latin) ; 24 h à deux aiguilles, une piste de 60 minutes avec un repère toutes les 5 minutes (la petite aiguille se lit sur les chiffres).

`TickMetrics` rassemble les épaisseurs et les chiffres agrandis. `NumeralEmphasis` décide quels chiffres d’un solaire de 24 h sont agrandis (`none`, `everyThreeHours`, `evenHours`). Par défaut : toutes les trois heures à une aiguille, aucune emphase à deux aiguilles. Les valeurs se règlent avec les aperçus de `DialView+Previews24.swift`. Pour l’instant, `TickMetrics.standard` est la seule valeur transmise.

Les couleurs viennent de `DialTheme.resolve(background:dayNight:isDaytime:)` ; `Palette` donne les teintes de base ; `Color+OKLCH` les conversions.

## 6. L’écran principal

`ClockScreen` est le cœur de l’app. Un `TimelineView` le recalcule chaque seconde (`content(at:)`) : instant à afficher (heure réelle, ou date et heure explorées), `ClockInput`, `ClockState`, anneau, bande, détails, condition du ciel, fenêtres du quantième, puis mise en page.

La colonne de l’horloge, de haut en bas : nom du cadran, cadran, nom de l’heure latine et lecture numérique, heure légale, ligne de date (cadran latin), condition du ciel, bande du ciel, lieu, ligne d’exploration, boutons de retour.

Settings → Display suit cet ordre. Pour le cadran latin : Dial name, Latin hour name, Time readout, Legal time, Date, puis la suite. Pour les autres cadrans, la date est dans le cadran : Date et Weekday suivent directement le nom du cadran (et Second hand sur le cadran légal).

Settings → Look comporte une section « Sky ring » : Show ring, Transition duration, Golden hour, Up to. L’interrupteur de l’heure dorée est placé avec les crépuscules, pour grouper tout ce qui touche à l’anneau. La section « Day and night » règle l’indicateur jour/nuit et le Début de la nuit (premier choix : Coucher du soleil).

Autres points :

- **Lieux** : `PlaceStore` garde trois mémoires, dont le lieu de référence (Main location). Le lieu exploré (`exploration`) et la date fixée (`timeExploration`) sont temporaires et jamais enregistrés.
- **Panneaux** : Details et Settings (`SidePanel`), à côté de l’horloge en écran large, dessous en écran étroit. Onglets de Settings : Look (`appearance`), Place, Time, Display. `SettingsTab.panelsNeededHeight` estime la hauteur nécessaire pour décider d’afficher Details en plus de Settings pendant une exploration.
- **Mise à jour** : tout changement de `UserDefaults` déclenche `reloadOptions()`, qui relit `DialDisplay` et `DialLook` et passe au cadran suivant si le cadran affiché vient d’être désactivé.
- **Retournement** : quand l’origine de l’échelle change alors que le cadran reste le même (lever et coucher en « switching », ou changement de « Zero position » ou de « Hours »), `ClockScreen` baisse l’opacité du cadran (`dialOpacity`, repéré par `DialFlip`) puis la ramène à 1 en 1.2 s (0,3 s avec Reduce Motion). Ce n’est pas un vrai fondu enchaîné entre deux états : il aurait fallu dessiner deux cadrans, pour un événement qui n’arrive que deux fois par jour.
- **Navigation** : balayage, flèches, touches du clavier et menus (`ClockCommands`) convergent vers `go(_:)`.
- **Accessibilité** : le cadran est un seul élément VoiceOver (nom, heure, nom de l’heure latine) avec les actions Next Dial et Previous Dial ; les contrôles restent affichés avec VoiceOver et Switch Control ; Reduce Motion remplace le glissement par un fondu ; le texte suit Dynamic Type jusqu’à `accessibility1`.
- **Captures** : `ScreenshotClock.apply(_:)` fige l’instant pour les captures.

## 7. Conventions de travail

- Petites étapes testables, une à la fois ; code complet d’un fichier dès que plus de trois modifications y sont nécessaires.
- Commit à la fin d’un chantier, pas à chaque étape.
- Commentaires et noms de variables en français quand c’est un commentaire ; identifiants en anglais.
- Chaînes d’interface en anglais, traduites dans le catalogue ; apostrophes courbes dans les textes français. Les traductions sont adaptées au contexte, pas littérales.
- Quand un même mot anglais demande deux traductions (genre, sens), on utilise des clés symboliques, avec l’anglais et le français saisis dans le catalogue : par exemple `ring.fade.none` (« Aucune », durée) et `ring.upTo.none` (« Aucun », crépuscule). Le catalogue identifie un texte par son anglais : sans clé distincte, une seule traduction est possible.
- Toute évolution fonctionnelle ou esthétique est jugée sur : ergonomie et élégance, originalité et pertinence, respect des Human Interface Guidelines, règles de l’art, économie des ressources (mémoire, CPU).

### Ajouter une option par cadran

1. Une clé dans `PrefKey` (apparence) ou un bit dans `DialDisplay` (affichage) ; bit inversé si l’option doit être active par défaut.
2. Le champ dans `DialLook` (et `stored(for:)`) ou la propriété dans `ClockScreen`.
3. La ligne dans `SettingsPanel` ou `AppearanceSettings`, avec ses conditions d’affichage, à la place qui reflète l’ordre de la colonne de l’horloge.
4. La chaîne dans le catalogue, en anglais et en français (clé symbolique si le mot est ambigu).
5. La mention dans `docs/` et dans `README.md`.
6. Un test dans SolarCore si la règle est pure.

### Ajouter un cadran

1. Un cas dans `DialKind` (l’ordre des cas fixe l’ordre de défilement), avec ses propriétés.
2. `screenTitle` et `spokenTitle` (textes localisés).
3. Les réglages de premier lancement dans `DialDisplay.firstLaunch(for:)`.
4. `EnabledDials` prend en charge un nouveau cadran sans migration.

### Tests

- **SolarCore** : `cd SolarCore && swift test`.
- **App** : cible `HorlogeSolaireTests` (Swift Testing, hébergée dans l’app), schéma partagé `HorlogeSolaire`. ⌘U sur My Mac, puis sur le simulateur iOS de référence, ou `xcodebuild test -scheme HorlogeSolaire -destination 'platform=macOS'`. Il n’y a pas d’intégration continue : on lance les tests avant un commit qui touche aux réglages ou au dessin.
- **Préférences** : chaque test utilise un `UserDefaults(suiteName:)` unique, supprimé à la fin ; les vrais réglages ne sont jamais touchés.
- **Instantanés** : `DialSnapshot.render(dial:layout:instant:…)` rend un `DialView` avec `ImageRenderer`, à l’instant fixe du 21 juin 2026, 10:09:36 (heure légale de Zurich, coordonnées de Lausanne), à 240 pt et à l’échelle 2. Seul le cadran légal lit 10:09:36 ; les cadrans solaires lisent leur propre heure. Les références sont dans `HorlogeSolaireTests/Snapshots/<nom>-<plateforme>.png` et lues dans le bundle de tests. L’app étant sandboxée, un candidat est écrit dans le dossier temporaire du conteneur : on le copie à la main après contrôle visuel. Tolérance : 6/255 par canal et 0,2 % de pixels. Les références macOS sont enregistrées sur macOS 27.2.1 ; les références iOS, sur un simulateur fixe (pas un appareil réel : l’échelle et la taille d’écran changeraient le rendu). On ne les régénère qu’après un changement de dessin voulu, car chaque régénération alourdit l’historique Git.
- **Fragilité connue** : la police serif du système (chiffres) et `DialDateText` (qui suit `Calendar.current`, donc la langue du système) rendent certains éléments dépendants de la machine. Les instantanés n’affichent donc pas le jour de la semaine.

## 8. Décisions de conception

- **Une mise en page, pas un cadran de plus.** Le 24 h est un réglage de chaque cadran.
- **Sobriété.** Aucune emphase des chiffres sur les cadrans de 24 h à deux aiguilles (largeur des repères de 12 h : 4). Les cadrans de 24 h à une aiguille agrandissent un peu les chiffres toutes les trois heures.
- **Minuit.** Il s’écrit 24 sur le cadran, mais la lecture numérique reste 00:00.
- **Zéro choisi seulement là où il a un sens.** Latin de 12 h et solaires de 24 h ; ailleurs, il est imposé.
- **Latin.** Une seule aiguille (l’index). En 24 h : lever à gauche, midi en haut, deux séries de chiffres romains. Le nom de l’heure (serif italique) et la lecture numérique sont deux réglages indépendants : quand les deux sont affichés, le nom passe au-dessus.
- **« Switching » est facultatif.** Le défaut du latin de 12 h reste « Bottom ». Le saut de 180° tombe sur un événement qui a un sens (lever, coucher) ; on l’adoucit par un fondu, sans le masquer.
- **Anneau du ciel : calcul et affichage séparés.** SolarCore calcule les zones réelles ; les choix d’affichage (visibilité, heure dorée, limite des crépuscules, transition) sont des préférences par cadran. Le latin de 12 h montre toute la phase en cours, ce qui évite à la fois la superposition des arcs d’avant et d’après le lever et un anneau à moitié vide.
- **Near twilight.** En temps réel, seul l’arc proche de l’aiguille apparaît pendant la transition ; en exploration, l’anneau est toujours complet, pour que l’on comprenne le ciel de la date choisie.
- **Date.** Fenêtre à 3 h sur les cadrans solaires et légal (elle remplace le chiffre qui s’y trouve en 24 h) ; texte sous le cadran latin, juste sous l’heure légale, toujours avec le jour de la semaine complet.
- **Abréviation du jour.** Trois lettres exactement, sans point, en majuscules dans la fenêtre.
- **Panneau Display.** Il propose les réglages dans l’ordre où ils apparaissent à l’écran, de haut en bas ; l’ordre du cadran latin diffère donc de celui des autres cadrans.
- **« Keep screen on »** est un réglage de l’app entière : il est dans Look, section Whole app.

## 9. Points à nettoyer

Relevés à la lecture du code, sans conséquence fonctionnelle.

- `SolarCore/…/Model/DialLayout 2.swift` contient la structure `DialLayout`, alors que `DialLayout.swift` contient `CycleHours` et `ZeroPosition`. Renommer le premier (par exemple en `DialLayoutOptions.swift`), ou regrouper les trois types.
- `DialView.swift` : deux surcharges sans thème semblent inutilisées, `drawFace(_:)` et `drawSymbol(_:isDay:)`.
- En-têtes dupliqués : `EnabledDials.swift`, `LegacyDial.swift`, `SwitchingZeroTests.swift`. `ClockState.swift` n’en a pas.
- Commentaires périmés : `DialDisplay.key(for:)` (« quatre variantes latines »), `DialKind.settingsGroup` (le `switch` renvoie désormais `rawValue` dans tous les cas).
- `DialKind.swift` contient trois extensions de nature différente (entrée du calcul, zéro, aiguilles) : à répartir.
- `PrefDefault` (« futurs réglages ») : commentaire à reformuler.
- `ScreenshotClock` : à retirer ou à garder derrière un drapeau de compilation avant la publication.

## 10. Pour la suite

- **Performance.** Chaque seconde, `ClockScreen` recalcule état, anneau, bande et détails, et chaque changement de `UserDefaults` relit les préférences. Les mesures sont à faire dans leur propre chantier.
- **Tests.** SolarCore est bien couvert (y compris le zéro « switching » et l’anneau). L’app a une cible de tests, `HorlogeSolaireTests`, qui couvre `LegacyDialMigration`, `DialLook.layout(for:)` et des instantanés (macOS et iOS). Reste à couvrir : `EnabledDials`, `DialLook.stored(for:)` (il lit `UserDefaults.standard` : prévoir un paramètre `defaults`) et `DialDateText` (paramètre `calendar`).
- **Intégration continue.** Aucune pour l’instant. Un essai sur le runner `xcode-27` (branche `v2`, 24 décembre 2026) n’a jamais démarré : le job est resté en file d’attente. Le seul workflow du dépôt reste la publication de la documentation (`mk-docs-pages.yml`). À reprendre si le dépôt reçoit des contributions externes.
- **Évolutions notées.** Page de préférences de design pour `TickMetrics`, valeur définitive de `fiveMinuteWidth`, réglage des hauteurs de `panelsNeededHeight`. Idée en réserve : une courte légende sous « Zero position » quand « Switching » est choisi, puisque l’étiquette seule n’explique pas son effet.
