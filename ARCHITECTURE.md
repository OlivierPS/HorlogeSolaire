# Architecture ⬩ Analog Solar Clock

Ce document décrit comment l’app est construite et pourquoi. Il sert de point de départ à chaque nouveau chantier, et de guide à qui lit le code pour la première fois. Il est à jour au 30 décembre 2026, sur la branche `v2`, après la refonte de l’anneau du ciel (`SkyRingConfig`), le renommage de `DialKind` en `TimeType`, la mise en place des slots (modèle, magasin, migration, écran), la refonte du panneau Settings en quatre onglets, la gestion des slots dans l’interface, le changement de type d’heure d’un slot, la zone de saisie des lieux (ville la plus proche), la section Home location de Settings et l’alignement du vocabulaire du code (`timeType`, `Slot…`), le nouvel ordre des onglets de Settings (Look, Slots, Explore, Settings), l’exploration du temps (presets de dates et d’heures, `DayEvents`), l’accordéon de Look et d’Explore, la condition « Solar noon » les deux emplacements de la date (fenêtres du cadran, ligne de date), les préréglages de slots (`SlotPresets.json`, menu « New ») l’affichage de la position du zéro (valeur enregistrée, valeur affichée), puis le lieu par slot (lieux mémorisés, destinations d’Explore, ligne d’identité du slot, secondes de la lecture de l’heure légale), puis l’ordre des slots par glisser-déposer (`SlotDragItem`, `SlotDropDelegate`), puis la seconde ligne d’heure (icône, secondes facultatives, heure solaire vraie sous un cadran légal, `ClockTimeText`), puis Details à la demande (panneaux indépendants, panneau d’exploration, `ExplorationDetails`).

Le code et ses commentaires sont en français ; les textes de l’interface sont en anglais, avec une traduction française dans le catalogue de chaînes.

La version 1 n’a jamais été publiée : la branche `v2` est une évolution de l’app, non une migration. Le code ne garde donc aucune compatibilité avec d’anciens formats de réglages au-delà de ce qui existe déjà (voir « Nettoyage du code » dans [CHANTIERS.md](CHANTIERS.md)).

Vocabulaire : le [Lexique](Architecture/glossary.md) fixe le sens des mots *Dial*, *Time type*, *Slot*, etc. Dans le code, un `TimeType` s’appelle `timeType` (étiquette, variable) et un slot `slot` ; les noms en `Dial` (`DialView`, `DialPainter`, `DialLayout`, `DialPhase`, `DialArea`) désignent l’objet qu’on lit. Restent quelques exceptions : les anciens lecteurs de la version 1 (`DialLook`, `DialDisplay`), des variables d’aperçus et de tests, et des commentaires (voir « Nettoyage du code » dans [CHANTIERS.md](CHANTIERS.md)).

Le document est réparti en plusieurs fichiers, dans `Architecture/` (table « Documents » plus bas), pour rester lisible et de taille raisonnable.

Ce qui reste à faire est décrit dans [CHANTIERS.md](CHANTIERS.md).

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

| Chemin                                                    | Rôle                                                         |
|-----------------------------------------------------------|--------------------------------------------------------------|
| `SolarCore/Sources/SolarCore/Calculation`                 | Éphéméride, heures, heures latines, zones du ciel (`SkyZones`), bande (`SkyStripCalculator`), opacité de l’anneau (`SkyRingOpacity`), repères solaires du jour (`DayEvents`), détails (`TimeDetailsCalculator`, `ExplorationDetails`) |
| `SolarCore/Sources/SolarCore/Model`                       | Types : `ClockInput`, `ClockState`, `TimeType`, `DialLayout` (avec `CycleHours` et `ZeroPosition`), `DialPhase`, `NightStart`, `PlaceRecord`, `PlaceMemory`, `PlaceList`, `SavedPlace`, `City`, `CityIndex` et `NearestCity`, `GeoDistance`, `CoordinateParser`, `SkyRing`, `LatinHour`, `ClockSlot`, `ClockSlotList`, `LegacyDial`, `LegacySkyValues`, `LegacySlotMigration` |
| `SolarCore/Sources/SolarCore` (racine)                    | `RingVisibility.swift` (`RingVisibility`, `RingTransitionDuration`, `SkyRingConfig`), `TwilightLimit.swift`, `SkyTransition.swift` (`SkyTransition`, `SkyTransitions`), `SkyRingCalculator+Config.swift`, `SkyCondition.swift` |
| `SolarCore/Sources/SolarCore/Time`, `Formatting`, `Color` | Fuseaux, formats (dont la ligne de date, `DateLine`, et le texte de l’heure légale, `ClockTimeText`), couleurs                                   |
| `SolarCore/Tests/SolarCoreTests`                          | Tests unitaires, valeurs de référence (Meeus, six latitudes) |
| `HorlogeSolaire/Clock`                                    | Écran principal (`ClockScreen`), commandes de menu, contrôles (`SlotControls`) et navigation entre slots (`SlotKeyboardNavigation`), exploration du temps, bande du ciel, titres des slots (`ClockSlot+Title`), action d’affichage d’un slot (`ShowSlotAction`) |
| `HorlogeSolaire/Panels`                                   | Panneaux latéraux : Settings (onglets Look, Slots, Explore, Settings), Details ; liste des slots actifs et bouton de gestion (`SlotsSettings`), sheet de gestion des slots (`SlotsSheet`), type et délégué du glisser-déposer des slots (`SlotDragItem`, `SlotDropDelegate`) ; section Home location de l’onglet Settings (`AppSettings`, `HomeLocationSettings`) ; section ouvrable (`PanelDisclosureStyle`, `PanelSectionLabel`) et composants communs |
| `HorlogeSolaire/Place`                                    | Lieux : catalogue de villes (`CityCatalog`), recherche (`CitySearchView`), zone de saisie (`PlaceEntryZone`, `PlaceDraft`), lieux mémorisés (`PlaceStore`), destinations (`PlaceShortcuts`), feuille de saisie (`OtherPlaceSheet`), renommage (`RenamePlaceView`), localisation (`LocationFetcher`) ; voir [Les lieux](Architecture/places.md) |
| `HorlogeSolaire/Dial`                                     | Dessin du cadran (`DialView`), aiguilles, trotteuse, graduations |
| `HorlogeSolaire/Settings`                                 | Préférences et slots : clés (`PrefKey`, `DisplayKey`), `DialLook`, `DialDisplay`, inventaire des réglages d’un slot (`SlotSettingsKeys`), magasin (`ClockSlotStore`), préréglages (`SlotPreset`, `SlotPresetCatalog`), migrations |
| `HorlogeSolaire/Theme`                                    | `Palette`, `DialTheme`, couleurs OKLCH                       |
| `HorlogeSolaireTests`                                     | Tests de l’app (Swift Testing) et instantanés                |
| `Tools/make_cities.py`                                    | Fabrique le JSON des villes (GeoNames)                       |
| `Tools/count_lines.py`                                    | Donne un décompte des lignes de code, de commentaires, etc.  |
| `HorlogeSolaire/Resources` | Ressources : catalogues de chaînes (`Localizable.xcstrings`, `InfoPlist.xcstrings`), villes (`cities.json`), préréglages de slots (`SlotPresets.json`) |
| `Tools/SlotPresets.schema.json` | Schéma JSON de `SlotPresets.json` (valeurs admises, champs obligatoires) |
| `Scripts/screenshot-prep.sh`                              | Préparation des captures                                     |
| `docs/`                                                   | Guide de l’utilisateur (MkDocs, publié sur GitHub Pages)     |

## Documents

| Document | Contenu |
| --- | --- |
| [Le type d’heure et la mise en page](Architecture/time-types.md) | Les quatre types d’heure, la mise en page, le zéro « switching », ce que produit le calcul |
| [L’anneau du ciel, le jour et la nuit](Architecture/sky-ring.md) | L’anneau du ciel (calcul et affichage) ; le jour et la nuit du cadran |
| [Les slots et les préférences](Architecture/slots-and-preferences.md) | Les slots, leur liste et leur magasin, les réglages d’un slot, les clés, les migrations |
| [Les préréglages](Architecture/presets.md) | Les préréglages de slots : fichier JSON et schéma, chargement, création d’un slot, menu « New », ajouter ou modifier un préréglage |
| [Le dessin](Architecture/drawing.md) | Le dessin du cadran |
| [L’écran principal](Architecture/clock-screen.md) | L’écran principal, les panneaux, la navigation |
| [L’exploration](Architecture/exploration.md) | Explore : le lieu et le temps explorés, les presets de dates et d’heures, `DayEvents` |
| [Les lieux](Architecture/places.md) | Le lieu de référence (Home location), le lieu du slot, les lieux mémorisés et leurs destinations, la zone de saisie, la ville la plus proche, le clavier |
| [Conventions de travail](Architecture/conventions.md) | Conventions de travail ; recettes (ajouter une option, un type d’heure, un slot) ; pièges ; tests |
| [Décisions de conception](Architecture/design-decisions.md) | Les décisions de conception, et pourquoi |
| [Lexique](Architecture/glossary.md) | Le lexique : Dial, Time type, Slot, etc. |
