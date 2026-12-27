# Chantiers ⬩ Analog Solar Clock

Ce document liste les chantiers à venir, un par fiche, et sert de point d’entrée à chaque nouveau fil de travail. Il complète `ARCHITECTURE.md` (qui décrit l’état du code) : ici, on décrit ce qui reste à faire, dans quel ordre et avec quelles questions ouvertes.

Mis à jour au 27 décembre 2026, après la fin du chantier « Slots : modèle » (branche `v2`). À reprendre à la fin de chaque chantier : fiche terminée → la retirer d’ici et la décrire dans `ARCHITECTURE.md`.

## Socle commun

### Projet

- App SwiftUI pour macOS, iOS et iPadOS : une horloge analogique qui affiche l’heure solaire, avec différents cadrans.
- Dépôt GitHub `OlivierPS/HorlogeSolaire`, branche `v2` ; dépôt local `/Volumes/SSD 103/GitHub/HorlogeSolaire`.
- Deux couches : `SolarCore` (paquet Swift sans interface : calculs, modèles, formats, tests) et `HorlogeSolaire` (app). Dossiers de l’app : `Clock` (écran), `Panels` (panneaux latéraux), `Place` (lieux), `Settings` (préférences, slots, migrations), `Dial` (dessin), `Theme`. Autres : `Tools/make_cities.py`, `Scripts/`, `docs/` (guide de l’utilisateur, MkDocs).
- L’état du code est celui du dernier commit de `v2` : le consulter par le connecteur GitHub (historique et fichiers), pas de mémoire.

### Méthode de travail

- Répondre en français ; chaînes d’interface et commandes en anglais ; apostrophe typographique `’` ; titres Markdown décalés d’un niveau (ne pas commencer par H2).
- À chaque demande touchant à la fonction ou à l’esthétique, donner ses réflexions et appréciations sur : l’ergonomie et l’élégance de l’interface, l’originalité et la pertinence des changements, le respect des *Human Interface Guidelines*, les règles de l’art, l’économie de ressources (mémoire, CPU).
- Méthode « pas à pas » : de petites étapes testables, une à la fois. Annoncer les fichiers touchés avant chaque étape et attendre le feu vert. Au-delà de trois modifications dans un fichier, donner le fichier en entier. Donner la commande de commit à la fin d’une étape validée.
- Ne rien casser de ce qui fonctionne : tests (⌘U sur My Mac, puis sur le simulateur iOS de référence), instantanés sans régénération, un tour rapide de l’app.
- Un renommage d’identifiant ne change jamais une `rawValue` : elles forment les clés de préférences et les noms des instantanés.

### Pièges déjà rencontrés

- Le connecteur GitHub tronque les gros fichiers (par exemple `ClockScreen.swift`, 34 Ko) : demander la sortie de `sed -n 'N,$p' fichier`.
- Deux vues alternatives avec le même `.id(...)` ne se remplacent pas correctement sur macOS (onglets Look et Display) : leur donner des identifiants distincts, par exemple `"look.\(slot.id)"` et `"display.\(slot.id)"`.
- `ClockSlot.generatedID(serial:)` est interne à SolarCore : seul `ClockSlotList` fabrique des identifiants ; un test construit le sien.
- La liste des slots n’est lue qu’au lancement : toute modification passe par `ClockSlotStore`, jamais directement par `UserDefaults`.
- Tests : `UserDefaults(suiteName:)` isolé et supprimé à la fin ; dans `#expect(…, "message")`, le message est un littéral ou une interpolation, jamais une variable ; pas de variable portant le nom d’une fonction (`let slot = slot(…)`) ; pas d’appel qui modifie un état dans `#expect`.
- Un `git diff` ouvre `less` : `q` pour sortir, ou `git --no-pager diff`.
- Les gros fichiers de documentation se mettent à jour par script Python à ancres exactes (le script s’arrête sans rien écrire si une ancre manque).

### Prompt de reprise (modèle)

> Reprends le chantier « NOM » du projet Horloge solaire. Lis `CHANTIERS.md` (socle commun et fiche « NOM »), puis `ARCHITECTURE.md` (sections indiquées par la fiche) et les fichiers cités. Donne-moi d’abord tes réflexions (ergonomie, HIG, règles de l’art, ressources) et un découpage en petites étapes testables. Ne modifie aucun fichier avant mon feu vert.

## Ordre conseillé

1. Interface de gestion des slots (fiche 1). Elle débloque les fiches 2, 4 et 5.
2. Vocabulaire (fiche 2), de préférence avec ou juste après la fiche 1.
3. Préréglages (fiche 4) et lieu par slot (fiche 5), une fois la gestion en place.
4. Designs : moteur (fiche 3), indépendant, mais plus gros ; il vaut mieux que l’interface de gestion laisse une place pour le choix d’un design.
5. Nettoyage (fiche 6), tests et intégration continue (fiche 7), performance (fiche 8), évolutions (fiche 9) et publication (fiche 10), au fil de l’eau.

## 1. Interface de gestion des slots

**Objectif.** Permettre d’ajouter, dupliquer, supprimer, réordonner, renommer et activer les slots depuis l’interface.

**État.** Le modèle et le magasin sont prêts (aucun code de modèle à écrire).

- `ClockSlot` (SolarCore) : `id` opaque (`slot01`…, le prochain est `slot05`), `name` facultatif, `timeType`, `isActive`, et `designID`, `handsID`, `variantID`, `place` (stockés, ignorés par le dessin).
- `ClockSlotList` (SolarCore, pure) : au moins un slot actif ; `add`, `duplicate`, `remove`, `move`, `setActive`, `rename`, `next(after:)`, `previous(before:)`. Elle peut refuser une opération : vérifier ses règles dans le code.
- `ClockSlotStore` (app, `Settings/`, `@MainActor`, `@Observable`) : `list`, `currentSlot`, `nextSlot`, `previousSlot`, `activeCount`, `select(_:)`, `add(timeType:name:)`, `duplicate(id:)`, `remove(id:)`, `move(id:to:)`, `setActive(_:id:)`, `rename(id:to:)`. Chaque modification est persistée d’un coup ; supprimer efface les réglages du slot, dupliquer les copie ; si le slot affiché disparaît ou est désactivé, le suivant actif s’affiche.
- Nom affiché : `ClockSlot.displayTitle` (`Clock/ClockSlot+Title.swift`), c’est-à-dire le nom saisi, sinon le nom localisé du type d’heure.
- Chaque fenêtre garde son slot dans un `@State` de `ClockScreen` ; le magasin ne retient que le dernier slot affiché.
- Aujourd’hui, seule la liste « Active dials » (Settings, onglet Look, section « Whole app », `Panels/ActiveDialsList.swift`) active ou désactive les quatre slots d’origine.

**Décisions déjà prises.** Le nom est un champ du slot, modifiable (nil = nom par défaut du type d’heure). Les identifiants sont opaques et jamais réutilisés. Le vocabulaire de l’interface (« Active dials », « Next Dial ») reste tel quel jusqu’à ce chantier.

**À décider d’abord (réflexions avant de coder).**

- Où vit la gestion : nouvel onglet de Settings ou section de l’onglet existant ? Le panneau fait 300 pt de large en écran large ; voir `SettingsTab.panelsNeededHeight`.
- Comment ajouter (choix du type d’heure ; préréglages plus tard), dupliquer, supprimer (confirmation, annulation), réordonner (glisser sur Mac, mode édition sur iOS) et renommer.
- Le « nom par défaut » : bouton ou champ vide ? Une ligne avec titre et sous-titre (nom, type d’heure) ?
- Une limite du nombre de slots ? Que faire du dernier slot actif ?
- VoiceOver, Dynamic Type, clavier, différences Mac, iPhone et iPad.

**Découpage possible.** (1) Liste en lecture seule des slots avec nom et type d’heure ; (2) renommer ; (3) réordonner ; (4) ajouter et dupliquer ; (5) supprimer ; (6) retrait de `ActiveDialsList` au profit de la nouvelle liste.

**À lire.** `ARCHITECTURE.md` §4, §6, §7, §8, §11 ; `Panels/ActiveDialsList.swift`, `Panels/SettingsPanel.swift`, `Panels/AppearanceSettings.swift` ; `Settings/ClockSlotStore.swift` ; `SolarCore/Sources/SolarCore/Model/ClockSlotList.swift`.

## 2. Vocabulaire : dial, slot, type d’heure

**Objectif.** Faire coïncider le vocabulaire du code et de l’interface avec le lexique (`ARCHITECTURE.md` §11) : *Dial* est l’objet qu’on lit (design, aiguilles, mise en page), *Time type* ce qu’il affiche, *Slot* l’entrée que l’on parcourt.

**État.** Le mot « dial » désigne encore un slot ou un type d’heure à plusieurs endroits : `ClockScreen.dial`, `ActiveDialsList` (« Active dials »), `DialControls`, `ClockCommands` (menu « Dial », « Next Dial », « Previous Dial »), `ClockInput.init(…dial:layout:)`, `LegacyDialMigration`, des commentaires.

**À décider d’abord.** Les mots de l’interface en anglais et leur traduction (le catalogue identifie un texte par son anglais : clés symboliques si un même mot demande deux traductions). Un renommage d’identifiant ne change jamais une `rawValue`. À faire en étapes séparées d’un seul type de renommage chacune.

**À lire.** `ARCHITECTURE.md` §1, §9, §11 ; les fichiers cités ci-dessus.

## 3. Designs : moteur

**Objectif.** Séparer ce qu’on affiche (le quoi et le quand) de la manière de le dessiner, pour offrir plusieurs designs, jeux d’aiguilles et variantes.

**État.** Le slot stocke `designID` (défaut `classic00`), `handsID` (`nil` = jeu par défaut du design) et `variantID` (défaut `default`), mais le dessin les ignore. `HandStyle` (`clock.handStyle`, Dauphine ou Breguet) est encore en usage et sera remplacé par le jeu d’aiguilles. Le dessin actuel est `DialView` (un `Canvas` de 400 unités) et `DialPainter`.

**Notions du lexique.**

- *Design* : le dessin choisi dans un catalogue ; bitmap ou dessiné ; il déclare les mises en page qu’il supporte (12 h ou 24 h, nombre d’aiguilles, positions du zéro).
- *Variante* : le jeu de couleurs de jour d’un design. *Variante nuit* : sa contrepartie facultative, affichée quand `DialPhase` vaut `night` ; certains designs l’ont d’emblée, d’autres la recevront plus tard ; **règle de repli quand elle manque : à décider**.
- Le nombre d’aiguilles dépend du design ; seul le latin impose toujours un index unique. Les échelles de graduations (`tickScale`, §5) relèveront du design.

**À faire en premier.** Vérifier que le code sépare bien le « quoi et quand » (`ClockState`, anneau du ciel, bande, indications : des données complémentaires au temps affiché) du « comment » (le dessin). L’anneau du ciel et les indications sont des données, pas un design.

**À décider d’abord.** Format du catalogue de designs ; chargement paresseux (mémoire) ; comment un design déclare ses capacités ; où choisir le design dans l’interface des slots ; compatibilité avec les instantanés de tests.

**À lire.** `ARCHITECTURE.md` §3, §5, §11 ; `HorlogeSolaire/Dial/` ; `HorlogeSolaire/Theme/` ; `SolarCore/Sources/SolarCore/Model/ClockSlot.swift`.

## 4. Préréglages (*presets*)

**Objectif.** Créer un slot à partir d’un préréglage.

**État.** Un préréglage est une copie de réglages appliquée à la création d’un slot, sans lien durable ; il mémorise tout sauf le nom et le lieu. `SlotSettingsSnapshot` et `SlotSettingsKeys.apply` fournissent déjà le mécanisme de copie. Il existe un fichier `Clock/Preset+Title.swift` : vérifier à quoi se rapporte le type `Preset` dans le code avant de partir de cette base.

**Dépend de.** La fiche 1.

**À décider d’abord.** Les préréglages livrés avec l’app, les préréglages de l’utilisateur (enregistrer le réglage d’un slot), l’endroit de l’interface où on les choisit.

## 5. Lieu par slot

**Objectif.** Permettre à un slot d’avoir son propre lieu (par exemple un cadran pour une autre ville).

**État.** `ClockSlot.place` (`PlaceRecord?`, nil = suit « Main location ») est dans le modèle, mais l’écran ne l’utilise pas. L’écran garde trois mémoires de lieux (`PlaceStore`, `PlaceMemory`), un lieu exploré temporaire (`exploration`) et une date fixée (`timeExploration`).

**Dépend de.** La fiche 1.

**À décider d’abord.** Le rapport entre le lieu du slot, « Main location » et l’exploration ; l’interface pour choisir le lieu d’un slot ; l’effet sur le calcul de chaque seconde (le lieu est déjà passé à `activePlace.input(...)`) et sur la mémoire.

## 6. Nettoyage du code

Points relevés au §9 d’`ARCHITECTURE.md`, sans conséquence fonctionnelle.

- `DialView.swift` : surcharges sans thème apparemment inutilisées (`drawFace(_:)`, `drawSymbol(_:isDay:)`).
- En-têtes de fichier erronés ou dupliqués (`SkyTransition.swift`, `LegacySkyValues.swift`, `RingVisibility.swift` ; à vérifier : `LegacyDial.swift`, `SwitchingZeroTests.swift`).
- Organisation de SolarCore : ranger `SkyRingConfig`, `TwilightLimit`, `SkyTransition` et `SkyRingCalculator+Config` (à la racine de `Sources/SolarCore`) dans `Model` ou `Calculation`.
- Commentaires périmés ; le `switch` de `TimeType.settingsGroup` ; les trois extensions de `TimeType.swift` à répartir ; le commentaire de `PrefDefault`.
- Anciens lecteurs « par type d’heure » (`DialLook.stored(for: TimeType)`, `DialDisplay.stored(for: TimeType)`, leurs clés et `settingsGroup`) : à retirer le jour où l’on abandonne la reprise des réglages de la version 1.
- `ContentView` recrée `ClockScreen(initialSlot:)` à chaque balayage (il observe le magasin) : une copie non observée du dernier slot affiché l’éviterait.

## 7. Tests et intégration continue

- À couvrir : `DialDateText` (ajouter un paramètre `calendar`), puis l’interface (écran et panneaux : aucun test automatique aujourd’hui).
- Intégration continue : aucune. Un essai sur le runner `xcode-27` (branche `v2`, 24 décembre 2026) n’a jamais démarré (le job est resté en file d’attente). Le seul workflow est `mk-docs-pages.yml`. À reprendre si le dépôt reçoit des contributions externes.

## 8. Performance

Chaque seconde, `ClockScreen` recalcule état, anneau, bande et détails ; chaque changement de `UserDefaults` relit les réglages du slot affiché (`reloadOptions()`). Le coût mesuré reste à établir (Instruments), dans son propre chantier, avant toute optimisation.

## 9. Évolutions notées

- Page de préférences de design pour `TickMetrics` ; valeur définitive de `fiveMinuteWidth` ; réglage des hauteurs de `panelsNeededHeight`.
- Une courte légende sous « Zero position » quand « Switching » est choisi, puisque l’étiquette seule n’explique pas son effet.

## 10. Publication

- Retirer `ScreenshotClock` ou le garder derrière un drapeau de compilation.
- Mettre à jour `docs/` (guide de l’utilisateur) et `README.md` quand une fonction visible apparaît (en particulier avec la fiche 1).
- Préparation des captures : `Scripts/screenshot-prep.sh`.
