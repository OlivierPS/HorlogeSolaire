# Les slots et les préférences

[← Sommaire de l’architecture](../ARCHITECTURE.md)

Toutes les préférences sont dans `UserDefaults`. Les clés sont dans `ClockPreferences.swift` (`PrefKey`) et `DisplayPreferences.swift` (`DisplayKey`).

## Le slot

Un **slot** (`ClockSlot`, dans SolarCore) est ce qu’on voit à l’écran au repos et ce qu’un balayage change. Il porte :

- `id` : identifiant opaque et stable (`slot01` à `slot04` au départ, puis `slot05`, etc.). Il ne dit rien du type d’heure, ne se réutilise jamais et termine les clés de réglages ;
- `name` : nil pour le nom localisé par défaut du type d’heure, sinon le nom saisi (`ClockSlot.displayTitle`, dans `ClockSlot+Title.swift`) ;
- `timeType`, `isActive` ;
- `place` : le lieu du slot (`PlaceRecord?`, nil = suit la Home location), lu par l’écran : voir [Les lieux](places.md) ;
- `designID`, `handsID`, `variantID` : prévus par le modèle, stockés et copiés avec le slot, mais pas encore lus par le dessin.

`ClockSlotList` est la liste ordonnée, une valeur pure : au moins un slot actif, `add`, `duplicate`, `remove`, `move` (à une position, ou `move(id:onto:)` : sur un autre slot, pour le glisser-déposer), `setActive`, `rename`, `setTimeType`, `setPlace`, `next(after:)` et `previous(before:)` (qui sautent les slots inactifs et acceptent un identifiant inconnu). `ClockSlotList.initial()` crée quatre slots : `slot01` (solaire vrai), `slot02` (solaire moyen), `slot03` (latin), `slot04` (légal). La liste s’encode en JSON, avec un numéro de schéma.

`ClockSlotStore` (app, `@MainActor`, `@Observable`) garde la liste en mémoire. Elle est lue une seule fois dans `slots.list` au lancement, puis écrite d’un coup à chaque modification, avec l’identifiant du dernier slot affiché (`slots.current`). Une opération que la liste refuse ne change rien. Supprimer un slot efface ses réglages ; le dupliquer les copie. Si le slot affiché est supprimé ou désactivé, le suivant actif prend sa place. `ClockSlotStorage`, sans acteur, porte la lecture et l’écriture : la migration s’en sert aussi. `add(preset:)` crée un slot d’après un préréglage (type d’heure, référence de cadran, aiguilles et variante du préréglage, puis copie de ses réglages par `SlotSettingsKeys.apply`) : voir [Les préréglages](presets.md). `setPlace(_:id:)` fixe le lieu d’un slot, ou le fait suivre Home (nil), sans toucher à ses réglages.

À l’écran, chaque fenêtre garde son slot dans un `@State` (voir [L’écran principal](clock-screen.md)) ; le magasin ne retient que le dernier slot affiché, pour le prochain lancement et les nouvelles fenêtres.

## Réglages d’un slot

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
| 0 | `description` | Ligne d’identité du slot (réglage « Slot title ») : affichée en permanence, sous sa forme compacte (nom, sinon lieu hors Home et type d’heure abrégé) ; la forme complète (nom, lieu, type d’heure) n’apparaît qu’au tap sur le cadran |
| 1 | `readout` | Lecture numérique |
| 2 | `legalTime` | Heure légale en texte |
| 3 | `condition` | Condition du ciel |
| 4 | `place` | Nom du lieu |
| 5 | `skyStrip` | Bande du ciel de 24 h |
| 6 | `secondHand` | Trotteuse (cadran légal ; réglage de la section Dial, sous « Hands style ») |
| 7 | `dateHidden` | Bit **inversé** : absent = quantième affiché |
| 8 | `latinNameHidden` | Bit **inversé** : absent = nom de l’heure latine affiché |
| 9 | `weekday` | Jour de la semaine (fenêtre à gauche du quantième, cadrans non latins) |
| 10 à 12 | `dateLine` | Format de la ligne de date sous le cadran (`DateLineFormat` : 0 = aucune, 1 à 4 = les quatre formats). Champ numérique de trois bits, hors des options |
| 13 | `readoutSeconds` | Secondes dans la lecture numérique (`ClockState.readoutText(withSeconds:)`), **pour l’heure légale seulement** : seule l’heure légale est exacte à la seconde, les heures solaires reposent sur des approximations (équation du temps), donc ce réglage n’existe pas pour elles ; il est ignoré si le cadran n’affiche pas l’heure légale. Éteint par défaut |
| 14 | `legalTimeSeconds` | Secondes dans l’heure légale en texte (la seconde ligne sous la lecture, sous un cadran qui n’est pas légal ; `ClockTimeText`). Indépendant de `readoutSeconds`. Éteint par défaut |
| 15 | `solarTime` | Heure solaire vraie en texte (« HH:mm »), sous un cadran légal seulement. Distinct de `legalTime`, allumé par défaut pour tous les types d’heure mais ignoré sur le cadran légal. Éteint par défaut |

Les bits 10 à 12 forment un champ numérique (`DialDisplay.dateLine`), non des options : 0, la valeur par défaut, veut dire pas de ligne, et les valeurs brutes de `DateLineFormat` ne changent jamais.

Règle : une option qui doit être activée par défaut pour les réglages déjà enregistrés prend un bit inversé. Les jeux anciens la montrent alors sans migration. Une option désactivée par défaut prend un bit normal.

Quand un slot reçoit un lieu propre (« Use for this slot »), l’option `place` est activée (`DialDisplay.enablePlace(for:)`, testée) : un slot qui n’affiche pas son lieu serait trompeur. Rien n’est écrit si elle l’est déjà, et elle reste libre ensuite. Le retour à Home n’éteint rien.

## Réglages globaux

`look.blackBackground`, `display.keepAwake`, `slots.list`, `slots.current`.

## Clés de la version 1 et de l’ancien schéma

Elles sont conservées, jamais effacées, et ne sont plus écrites :

- le schéma « par type d’heure » : `<base>.<groupe>`, où le groupe est `TimeType.settingsGroup`, et les clés globales sans suffixe (`look.cycleHours`, etc.). `DialLook.stored(for: TimeType)`, `DialDisplay.stored(for: TimeType)` et `DialLook.key(_:for: TimeType)` les lisent encore, pour les migrations seulement ;
- `clock.dial` (dernier type d’heure affiché) et `dials.disabled` (types d’heure désactivés, séparés par des virgules), exposées par `LegacyDialMigration.displayedKey` et `disabledKey` ;
- `sky.ringMode`, `sky.showGoldenHour`, `sky.night` (l’ancien « Night begins at », devenu « Up to »).

## Migrations

Trois migrations s’exécutent une fois, au lancement, dans `HorlogeSolaireApp.init`, chacune avec son drapeau, **dans cet ordre**. Le magasin de slots n’est créé qu’après. Aucune migration ne supprime d’ancienne clé : on peut revenir en arrière.

1. `LegacyDialMigration.run()` (drapeau `migration.latinDialsMerged`) fusionne les quatre anciens cadrans latins en `TimeType.latin`, en reprenant le cadran affiché, la position du zéro et l’état désactivé. `LegacyDial` (dans SolarCore) porte la logique pure.
2. `SkyZonesMigration.run(_:)` (drapeau `migration.skyZonesPerDial`) convertit les anciens réglages du ciel : `sky.ringMode` et `sky.showGoldenHour` donnent `ring.mode` et `ring.golden` ; `sky.night` donne `ring.upTo`. La transition vaut 30 min et le début de la nuit prend `sunriseSunset`. La correspondance est pure, dans SolarCore (`LegacySkySettings.migrate`).
3. `SlotsMigration.run(_:)` (drapeau `migration.clockSlots`, posé à la fin) forme la liste des slots et le slot affiché à partir de `dials.disabled` et `clock.dial` (`LegacySlotMigration.migrate`, pure, dans SolarCore), puis copie, pour chacun des quatre types d’heure, ses anciens réglages sous les clés de son slot (`SlotSettingsKeys.legacySnapshot(for:)`). Seuls les réglages réellement enregistrés sont copiés, sous leur valeur lisible ; les anciens affichages globaux deviennent des options explicites. Si une liste de slots existe déjà, elle l’emporte et rien n’est copié.

Le test `SlotLookTests.afterTheMigrationASlotReadsLikeItsOldTimeType` garantit que, après la migration, lire un slot donne exactement ce que donnait la lecture par type d’heure.
