# Architecture ⬩ Analog Solar Clock

Ce document décrit comment l’app est construite et pourquoi. Il sert de point de départ à chaque nouveau chantier, et de guide à qui lit le code pour la première fois. Il est à jour au 28 décembre 2026, sur la branche `v2`, après la refonte de l’anneau du ciel (`SkyRingConfig`), le renommage de `DialKind` en `TimeType`, la mise en place des slots (modèle, magasin, migration, écran), la refonte du panneau Settings en quatre onglets, la gestion des slots dans l’interface, le changement de type d’heure d’un slot, la zone de saisie des lieux (ville la plus proche) et la section Home location de Settings.

Le code et ses commentaires sont en français ; les textes de l’interface sont en anglais, avec une traduction française dans le catalogue de chaînes.

Vocabulaire : le [Lexique](Architecture/glossary.md) fixe le sens des mots *Dial*, *Time type*, *Slot*, etc. Dans le code actuel, le mot « cadran » (et l’étiquette `dial:`) désigne encore un `TimeType` à de nombreux endroits (`DialLook`, `DialDisplay`, `ClockScreen`, commentaires). Ce vocabulaire se corrige au fil de la version 2.

Le document est réparti en plusieurs fichiers, dans `Architecture/` (table « Documents » plus bas), pour rester lisible et de taille raisonnable.

## Vue d’ensemble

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

## Arborescence

| Chemin | Rôle |
| --- | --- |
| `SolarCore/Sources/SolarCore/Calculation` | Éphéméride, heures, heures latines, zones du ciel (`SkyZones`), bande (`SkyStripCalculator`), opacité de l’anneau (`SkyRingOpacity`), détails |
| `SolarCore/Sources/SolarCore/Model` | Types : `ClockInput`, `ClockState`, `TimeType`, `DialLayout` (avec `CycleHours` et `ZeroPosition`), `DialPhase`, `NightStart`, `PlaceRecord`, `PlaceMemory`, `City`, `CityIndex` et `NearestCity`, `GeoDistance`, `CoordinateParser`, `SkyRing`, `LatinHour`, `ClockSlot`, `ClockSlotList`, `LegacyDial`, `LegacySkyValues`, `LegacySlotMigration` |
| `SolarCore/Sources/SolarCore` (racine) | `RingVisibility.swift` (`RingVisibility`, `RingTransitionDuration`, `SkyRingConfig`), `TwilightLimit.swift`, `SkyTransition.swift` (`SkyTransition`, `SkyTransitions`), `SkyRingCalculator+Config.swift`, `SkyCondition.swift` |
| `SolarCore/Sources/SolarCore/Time`, `Formatting`, `Color` | Fuseaux, formats, couleurs |
| `SolarCore/Tests/SolarCoreTests` | Tests unitaires, valeurs de référence (Meeus, six latitudes) |
| `HorlogeSolaire/Clock` | Écran principal (`ClockScreen`), commandes de menu, contrôles et navigation du cadran, exploration du temps, bande du ciel, titres des slots (`ClockSlot+Title`), action d’affichage d’un slot (`ShowSlotAction`) |
| `HorlogeSolaire/Panels` | Panneaux latéraux : Settings (onglets Look, Explore, Slots, Settings), Details ; liste des slots actifs et bouton de gestion (`SlotsSettings`), sheet de gestion des slots (`SlotsSheet`) ; section Home location de l’onglet Settings (`AppSettings`, `HomeLocationSettings`) ; section ouvrable (`PanelDisclosureStyle`, `PanelSectionLabel`) et composants communs |
| `HorlogeSolaire/Place` | Lieux : catalogue de villes (`CityCatalog`), recherche (`CitySearchView`), zone de saisie (`PlaceEntryZone`, `PlaceDraft`), mémoires (`PlaceStore`, `PlaceMemoriesSection`), localisation (`LocationFetcher`) ; voir [Les lieux](Architecture/places.md) |
| `HorlogeSolaire/Dial` | Dessin du cadran (`DialView`), aiguilles, trotteuse, graduations |
| `HorlogeSolaire/Settings` | Préférences et slots : clés (`PrefKey`, `DisplayKey`), `DialLook`, `DialDisplay`, inventaire des réglages d’un slot (`SlotSettingsKeys`), magasin (`ClockSlotStore`), migrations |
| `HorlogeSolaire/Theme` | `Palette`, `DialTheme`, couleurs OKLCH |
| `HorlogeSolaireTests` | Tests de l’app (Swift Testing) et instantanés |
| `Tools/make_cities.py` | Fabrique le JSON des villes (GeoNames) |
| `Scripts/screenshot-prep.sh` | Préparation des captures |
| `docs/` | Guide de l’utilisateur (MkDocs, publié sur GitHub Pages) |

## Documents

| Document | Contenu |
| --- | --- |
| [Le type d’heure et la mise en page](Architecture/time-types.md) | Les quatre types d’heure, la mise en page, le zéro « switching », ce que produit le calcul |
| [L’anneau du ciel, le jour et la nuit](Architecture/sky-ring.md) | L’anneau du ciel (calcul et affichage) ; le jour et la nuit du cadran |
| [Les slots et les préférences](Architecture/slots-and-preferences.md) | Les slots, leur liste et leur magasin, les réglages d’un slot, les clés, les migrations |
| [Le dessin](Architecture/drawing.md) | Le dessin du cadran |
| [L’écran principal](Architecture/clock-screen.md) | L’écran principal, les panneaux, la navigation |
| [Les lieux](Architecture/places.md) | Le lieu de référence (Home location), la zone de saisie, la ville la plus proche, le clavier |
| [Conventions de travail](Architecture/conventions.md) | Conventions de travail ; recettes (ajouter une option, un type d’heure, un slot) ; pièges ; tests |
| [Décisions de conception](Architecture/design-decisions.md) | Les décisions de conception, et pourquoi |
| [Lexique](Architecture/glossary.md) | Le lexique : Dial, Time type, Slot, etc. |

## Points à nettoyer

*Provisoire : à reporter dans `CHANTIERS.md`.*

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

## Pour la suite

*Provisoire : à reporter dans `CHANTIERS.md`.*

- **Performance.** Chaque seconde, `ClockScreen` recalcule état, anneau, bande et détails ; il ne relit plus ni la liste des slots ni `dials.disabled` (le magasin est en mémoire). Chaque changement de `UserDefaults` relit les réglages du slot affiché (`reloadOptions()`). Les mesures sont à faire dans leur propre chantier.
- **Tests.** SolarCore est bien couvert (y compris le zéro « switching », l’anneau, `DialPhase` et les slots : `ClockSlotTests`, `ClockSlotListTests`, `LegacySlotMigrationTests`). L’app a une cible de tests, `HorlogeSolaireTests`, qui couvre les trois migrations, l’inventaire et la copie des réglages d’un slot, `DialLook` et `DialDisplay` par slot, le magasin de slots et des instantanés (macOS et iOS). Le test qui garantit que « Night starts at » est ignoré pour le latin existe (`SlotLookTests`, avec `DialPhaseTests` dans SolarCore). Reste à couvrir : `DialDateText` (paramètre `calendar`) et l’interface, c’est-à-dire l’écran et les panneaux, qui n’ont aucun test automatique : on les vérifie à la main (balayage, panneaux, plusieurs fenêtres, iOS).
- **Intégration continue.** Aucune pour l’instant. Un essai sur le runner `xcode-27` (branche `v2`, 24 décembre 2026) n’a jamais démarré : le job est resté en file d’attente. Le seul workflow du dépôt reste la publication de la documentation (`mk-docs-pages.yml`). À reprendre si le dépôt reçoit des contributions externes.
- **Évolutions notées.** Page de préférences de design pour `TickMetrics`, valeur définitive de `fiveMinuteWidth`, réglage des hauteurs de `panelsNeededHeight`. Idée en réserve : une courte légende sous « Zero position » quand « Switching » est choisi, puisque l’étiquette seule n’explique pas son effet.
- **Version 2.** Le slot comme unité de travail est en place : modèle, liste, magasin, persistance par slot, migration, écran, panneaux et interface de gestion (liste des slots actifs ; sheet pour activer, renommer, réordonner, ajouter, dupliquer et supprimer). Restent : les préréglages, les designs, jeux d’aiguilles et variantes (`designID`, `handsID` et `variantID` sont stockés mais ignorés par le dessin) et le lieu propre à un slot (`place`). Les widgets sont envisagés pour la version 3.
