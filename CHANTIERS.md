# Chantiers ⬩ Analog Solar Clock

Ce document liste les chantiers à venir, un par fiche, et sert de point d’entrée à chaque nouveau fil de travail. Il complète `ARCHITECTURE.md` et le dossier `Architecture/` (qui décrivent l’état du code) : ici, on décrit ce qui reste à faire, dans quel ordre et avec quelles questions ouvertes.

Mis à jour au 30 décembre 2026 (branche `v2`). À reprendre à la fin de chaque chantier : fiche terminée → la retirer d’ici et la décrire dans `Architecture/`.

Depuis la dernière mise à jour, sont terminés et décrits dans `Architecture/` : l’ordre des onglets de Settings (Look, Slots, Explore, Settings) ; Explore replié au départ, avec « Greenwich » qui remplit seulement les champs ; l’exploration du temps (presets de dates des douze prochains mois, presets d’heures légales et solaires, `DayEvents`), voir `Architecture/exploration.md` ; l’accordéon de Look et d’Explore, avec remontée du titre de la section ouverte ; la condition du ciel (« Sky condition », avec « Solar noon ») ; la date sur le cadran (section Dial) et la ligne de date sous le cadran (menu « Date » et ses quatre formats) ; les préréglages de slots (`SlotPresets.json`, menu « New »), voir `Architecture/presets.md` ; l’affichage de la position du zéro (valeur enregistrée, valeur affichée), voir `Architecture/time-types.md`. Le lieu par slot (fiche 3) est terminé : lieux mémorisés (dix au plus), destinations d’Explore > Place, feuille « Other place… », lieu du slot (« Use for this slot », « Back to slot place »), ligne d’identité du slot, nom du lieu plus visible, trotteuse dans la section Dial, secondes de la lecture (heure légale seulement) ; voir `Architecture/places.md`, `exploration.md`, `clock-screen.md` et `slots-and-preferences.md`. Les fiches 2 (préréglages) et 3 (lieu par slot) sont retirées ; les autres fiches gardent leur numéro. La fiche 9 (ordre des slots par glisser-déposer) est terminée et retirée aussi : voir `Architecture/conventions.md` (« Gérer les slots dans l’interface », « Pièges SwiftUI et macOS ») et `Architecture/design-decisions.md`.

## Socle commun

### Projet

- App SwiftUI pour macOS, iOS et iPadOS : une horloge analogique qui affiche l’heure solaire, avec différents cadrans.
- Dépôt GitHub `OlivierPS/HorlogeSolaire`, branche `v2` ; dépôt local `/Volumes/SSD 103/GitHub/HorlogeSolaire`.
- Deux couches : `SolarCore` (paquet Swift sans interface : calculs, modèles, formats, tests) et `HorlogeSolaire` (app). Dossiers de l’app : `Clock` (écran), `Panels` (panneaux latéraux), `Place` (lieux), `Settings` (préférences, slots, migrations), `Dial` (dessin), `Theme`. Autres : `Tools/make_cities.py`, `Scripts/`, `docs/` (guide de l’utilisateur, MkDocs, publié) et `Architecture/` (documentation du code, non publiée).
- L’état du code est celui du dernier commit de `v2` : le consulter par le connecteur GitHub (historique et fichiers), pas de mémoire.

### Méthode de travail

- Répondre en français ; chaînes d’interface et commandes en anglais ; apostrophe typographique `’` ; titres Markdown décalés d’un niveau (ne pas commencer par H2).
- À chaque demande touchant à la fonction ou à l’esthétique, donner ses réflexions et appréciations sur : l’ergonomie et l’élégance de l’interface, l’originalité et la pertinence des changements, le respect des *Human Interface Guidelines*, les règles de l’art, l’économie de ressources (mémoire, CPU).
- Méthode « pas à pas » : de petites étapes testables, une à la fois. Annoncer les fichiers touchés avant chaque étape et attendre le feu vert. Donner la commande de commit à la fin d’une étape validée.
- Ne rien casser de ce qui fonctionne : tests (⌘U sur My Mac, puis sur le simulateur iOS de référence), instantanés sans régénération, un tour rapide de l’app.
- Un renommage d’identifiant ne change jamais une `rawValue` : elles forment les clés de préférences et les noms des instantanés.
- Préférer les commandes de terminal et les scripts Python (fournis en fichier) aux listes de remplacements à faire à la main : plus rapide et plus sûr. Un script travaille sur un dépôt propre (`git status --short` vide), compte ses occurrences avant d’écrire, s’arrête sans rien modifier si le compte diffère de l’attendu, borne les mots (`\b`) et protège les littéraux (clés de préférences, `@SceneStorage`). On construit et on teste ensuite, puis on commite.
- Toute modification de fichier passe par un script Python fourni en fichier : pas besoin d’expliquer à chaque fois comment le lancer. La règle « fichier complet au-delà de trois modifications » n’a plus cours.
- Ne pas répéter à chaque tour que le code n’a pas été compilé ni que les fichiers n’ont pas été modifiés : le dire une fois, au début du fil.

### Pièges déjà rencontrés

- Le connecteur GitHub tronque les gros fichiers (par exemple `ClockScreen.swift`, 34 Ko) : demander la sortie de `sed -n 'N,$p' fichier`. C’est aussi pourquoi `ARCHITECTURE.md` (50 Ko) a été réparti en documents de moins de 20 Ko.
- Un long script collé dans le terminal peut s’altérer (indentation, crochets) : le fournir sous forme de fichier, qu’on glisse dans la fenêtre du Terminal après `python3 `.
- Avec zsh, mettre des guillemets autour des motifs de `grep` : `--include="*.swift"`, sinon la commande échoue (« no matches found »).
- Xcode ouvre `Localizable.xcstrings` en JSON quand la vue « Show code review » est activée : la désactiver pour retrouver l’éditeur de catalogue.
- Deux vues alternatives avec le même `.id(...)` ne se remplacent pas correctement sur macOS (onglets Look et Display) : leur donner des identifiants distincts, par exemple `"look.\(slot.id)"` et `"display.\(slot.id)"`.
- `ClockSlot.generatedID(serial:)` est interne à SolarCore : seul `ClockSlotList` fabrique des identifiants ; un test construit le sien.
- La liste des slots n’est lue qu’au lancement : toute modification passe par `ClockSlotStore`, jamais directement par `UserDefaults`.
- Une chaîne d’interface avec interpolation est identifiée dans le catalogue par une clé à `%@` ou `%lld` : à ajouter en anglais et en français ; les anciennes clés restent « obsolètes » (stale) jusqu’à ce qu’on les retire à la main.
- Tests : `UserDefaults(suiteName:)` isolé et supprimé à la fin ; dans `#expect(…, "message")`, le message est un littéral ou une interpolation, jamais une variable ; pas de variable portant le nom d’une fonction (`let slot = slot(…)`) ; pas d’appel qui modifie un état dans `#expect`.
- Un `git diff` ouvre `less` : `q` pour sortir, ou `git --no-pager diff`.
- Les gros fichiers de documentation se mettent à jour par script Python à ancres exactes (le script s’arrête sans rien écrire si une ancre manque).
- La recherche de code du connecteur GitHub ne couvre pas la branche `v2` (zéro résultat) : pour retrouver les usages d’un type, demander `grep -rn "Nom" --include="*.swift" HorlogeSolaire HorlogeSolaireTests`.
- `@Entry` : une valeur d’environnement ne doit être ni une fermeture ni une classe créée dans la déclaration (avertissement du compilateur ; recalcul à chaque seconde dans le `TimelineView`). Voir `Architecture/conventions.md`.
- Tests de l’app : la struct est `@MainActor` (les types de l’app sont isolés sur le thread principal ; sinon avertissements sur `SlotSettingValue` et « Publishing changes from background threads »). Un texte qui vient d’un fichier se met dans la langue de l’interface : `Bundle.main.preferredLocalizations.first`, pas `Locale.current`. Voir `Architecture/conventions.md` et `Architecture/presets.md`.

### Prompt de reprise (modèle)

> Reprends le chantier « NOM » du projet Horloge solaire. 
> Nous travaillons sur la branche v2 du dépôt.
> Lis `CHANTIERS.md` (socle commun et fiche « NOM »), puis `ARCHITECTURE.md` (sommaire) et les documents de `Architecture/` indiqués par la fiche, avec les fichiers cités. Donne-moi d’abord tes réflexions (ergonomie, HIG, règles de l’art, ressources) et un découpage en petites étapes testables. Ne modifie aucun fichier avant mon feu vert.

## Ordre conseillé

1. Seconde ligne d’heure (fiche 10) : un chantier court, utile tout de suite ; le plein écran sur Mac (fiche 11) est à vérifier d’abord, il peut se réduire à rien.
2. Designs : moteur (fiche 1), indépendant, mais plus gros ; l’interface de gestion laisse déjà de la place au choix d’un design.
3. Nettoyage (fiche 4), tests et intégration continue (fiche 5), performance (fiche 6), évolutions (fiche 7) et publication (fiche 8), au fil de l’eau.

## 1. Designs : moteur

**Objectif.** Séparer ce qu’on affiche (le quoi et le quand) de la manière de le dessiner, pour offrir plusieurs designs, jeux d’aiguilles et variantes.

**État.** Le slot stocke `designID` (défaut `classic00`), `handsID` (`nil` = jeu par défaut du design) et `variantID` (défaut `default`), mais le dessin les ignore. `HandStyle` (`clock.handStyle`, Dauphine ou Breguet) est encore en usage et sera remplacé par le jeu d’aiguilles. Le dessin actuel est `DialView` (un `Canvas` de 400 unités) et `DialPainter`.

**Notions du lexique.**

- *Design* : le dessin choisi dans un catalogue ; bitmap ou dessiné ; il déclare les mises en page qu’il supporte (12 h ou 24 h, nombre d’aiguilles, positions du zéro).
- *Variante* : le jeu de couleurs de jour d’un design. *Variante nuit* : sa contrepartie facultative, affichée quand `DialPhase` vaut `night` ; certains designs l’ont d’emblée, d’autres la recevront plus tard ; **règle de repli quand elle manque : à décider**.
- Le nombre d’aiguilles dépend du design ; seul le latin impose toujours un index unique. Les échelles de graduations (`tickScale`) relèveront du design (`Architecture/drawing.md`).

**Design par défaut pour chaque type d’heure.** Tous les designs ne conviennent pas à tous les types d’heure. Aujourd’hui, changer le type d’heure d’un slot change aussi le cadran, puisqu’il n’y a qu’un design. Avec plusieurs designs, `ClockSlotList.setTimeType` devra garder le design du slot s’il supporte le nouveau type (mises en page déclarées), sinon prendre le design par défaut de ce type ; l’interface devra le dire.

**À faire en premier.** Vérifier que le code sépare bien le « quoi et quand » (`ClockState`, anneau du ciel, bande, indications : des données complémentaires au temps affiché) du « comment » (le dessin). L’anneau du ciel et les indications sont des données, pas un design.

**Règles de capacité à déplacer vers le design.** Aujourd’hui, ce qu’un cadran sait faire est décidé par le type d’heure et la mise en page, par des prédicats isolés : `TimeType.allowsZeroPositionChoice(cycleHours:)`, `allowsTwoHandsChoice(cycleHours:)` et `allowsNightStartChoice` ; la fenêtre de date (`!timeType.isLatin`, écrite en ligne dans `AppearanceSettings` et dans `ClockScreen` : à nommer à ce moment) ; les gabarits de graduations (`tickScale`) ; les éléments de la colonne de l’horloge qui dépendent du type d’heure (nom de l’heure latine, trotteuse du cadran légal). Ils passeront au design quand il y en aura plusieurs, pas avant. Pour les retrouver : `grep -rn "isLatin\|allows" --include="*.swift" HorlogeSolaire SolarCore`.

**À décider d’abord.** Format du catalogue de designs ; chargement paresseux (mémoire) ; comment un design déclare ses capacités ; où choisir le design dans l’interface des slots ; compatibilité avec les instantanés de tests.

**Préréglages.** Les préréglages (`SlotPresets.json`) portent déjà `reference` (= `designID`), `hands` et `variant`, que `ClockSlotStore.add(preset:)` copie dans le slot. Quand le catalogue de designs existera : valider `reference` contre lui (dans `SlotPresetsFileTests`) et remplacer `clock.handStyle` du fichier par `handsID` (numéro de schéma 2).

**À lire.** `Architecture/time-types.md`, `Architecture/drawing.md`, `Architecture/glossary.md`, `Architecture/presets.md` ; `HorlogeSolaire/Dial/` ; `HorlogeSolaire/Theme/` ; `SolarCore/Sources/SolarCore/Model/ClockSlot.swift`.

## 4. Nettoyage du code

Points relevés à la lecture du code, sans conséquence fonctionnelle.

- `DialView.swift` : surcharges sans thème apparemment inutilisées (`drawFace(_:)`, `drawSymbol(_:isDay:)`).
- En-têtes de fichier erronés ou dupliqués : `SkyTransition.swift` (dit `SkyTransitions.swift`), `LegacySkyValues.swift` (dit `LegacySkySettings.swift`), `RingVisibility.swift` (dit `SkyRingConfig.swift`, et contient `RingVisibility`, `RingTransitionDuration` et `SkyRingConfig`), `PlaceMemory.swift` (en-tête répété deux fois) ; à vérifier : `LegacyDial.swift`, `SwitchingZeroTests.swift`.
- Organisation de SolarCore : ranger `SkyRingConfig`, `TwilightLimit`, `SkyTransition` et `SkyRingCalculator+Config` (à la racine de `Sources/SolarCore`) dans `Model` ou `Calculation`.
- Commentaires périmés : le `switch` de `TimeType.settingsGroup` (deux branches identiques) ; `PrefDefault` (« futurs réglages »).
- `TimeType.swift` contient trois extensions de nature différente (entrée du calcul, zéro, aiguilles) : à répartir.
- Anciens lecteurs « par type d’heure » (`DialLook.stored(for: TimeType)`, `DialLook.key(_:for: TimeType)`, `DialDisplay.stored(for: TimeType)`, `DialDisplay.key(for: TimeType)` et `TimeType.settingsGroup`) : à retirer le jour où l’on abandonne la reprise des réglages de la version 1.
- `DialDateText.line(weekday:day:)` n’est plus utilisée (la ligne de date passe par `DateLine`) : à retirer, avec `weekdayName` si rien d’autre ne s’en sert.
- `ContentView` observe le magasin et recrée `ClockScreen(initialSlot:)` à chaque balayage : une copie non observée du dernier slot affiché l’éviterait.
- Catalogue de chaînes : retirer les anciennes clés devenues obsolètes (« …too far to be used », « Filled from… », « …Nearest listed city… ») une fois les nouvelles vérifiées.
- Catalogue de chaînes : retirer les clés devenues obsolètes du lieu par slot (« Back to home location », « Slot name », « Exploration: the clock shows this place in real time. Home location is unchanged. »).
- `PlaceEntryZone.swift` est long (résultats, offre de ville, actions) : envisager de sortir la logique de l’offre et des résultats dans un type testable.
- Vocabulaire restant : variables et paramètres `dial` qui contiennent un `TimeType` (aperçus de `Dial/`, tests, anciens lecteurs ci-dessus), et commentaires qui parlent encore de « cadran » pour un type d’heure ou un slot. Un renommage d’identifiant ne change jamais une `rawValue`.
- `Clock/Texts/Preset+Title.swift` ne contient aucun préréglage de slot : il donne les titres de `Season` et d’`EotPointKind` (presets de dates d’Explore). À renommer (par exemple `ExplorationPresets+Title.swift`).

## 5. Tests et intégration continue

- À couvrir : `DialDateText` (ajouter un paramètre `calendar`), puis l’interface (écran et panneaux : aucun test automatique aujourd’hui ; la zone de saisie des lieux se vérifie à la main).
- Intégration continue : aucune. Un essai sur le runner `xcode-27` (branche `v2`, 24 décembre 2026) n’a jamais démarré (le job est resté en file d’attente). Le seul workflow est `mk-docs-pages.yml`. À reprendre si le dépôt reçoit des contributions externes.

## 6. Performance

Chaque seconde, `ClockScreen` recalcule état, anneau, bande et détails ; chaque changement de `UserDefaults` relit les réglages du slot affiché (`reloadOptions()`). Le coût mesuré reste à établir (Instruments), dans son propre chantier, avant toute optimisation. Les `DateFormatter` créés chaque seconde (heure légale, ligne de date) en font partie.

## 7. Évolutions notées

- Page de préférences de design pour `TickMetrics` ; valeur définitive de `fiveMinuteWidth` ; réglage des hauteurs de `panelsNeededHeight` (celle de l’onglet Settings, 900, est une estimation).
- Une courte légende sous « Zero position » quand « Switching » est choisi, puisque l’étiquette seule n’explique pas son effet.
- Éditeur de nom des slots (`SlotsSheet`) : vérifier la fermeture du clavier sur iPhone, comme dans la zone de saisie des lieux.
- La section Home location est repliée par défaut, même quand le domicile est encore Greenwich : l’ouvrir d’office dans ce cas demanderait un état de plus.
- `SettingsTab.panelsNeededHeight` : avec l’accordéon, Look et Explore n’ont jamais plus d’une section ouverte. Les hauteurs actuelles (Look 1270, Explore 1360) supposent tout ouvert et sont très surestimées ; elles pourraient dépendre de la section ouverte, ce qui laisserait Details accompagner Settings plus souvent en exploration. À mesurer avant de changer.
- Presets d’heures (`DayEvents`) : les crépuscules (civil, nautique, astronomique) pourraient s’ajouter aux repères solaires ; le calcul part de midi légal du jour (limites : quelques minutes près des limites polaires, minuit solaire décalé d’une heure les deux jours de changement d’heure).
- Presets de dates : extraire la règle « douze mois à venir » (`TimeSettings`) dans SolarCore, avec des tests, et mettre en cache les points de l’équation du temps par année si les mesures le justifient (chantier performance).
- La logique d’accordéon (état unique, `isOpen`, remontée du titre) est répétée dans `AppearanceSettings` et `ExploreSettings` : à extraire si une troisième vue en a besoin. La remontée du titre laisse une petite saccade (délai de 250 ms) ; une autre technique de défilement pourrait la supprimer.
- Fenêtre de date sur le cadran latin : à dessiner avec un design (fiche 1) ; les fenêtres et la ligne de date sont deux réglages distincts, donc le menu de la section Dial s’ouvrira au latin le jour venu.
- Condition du ciel : la nuit n’a toujours pas de libellé (un « Solar midnight » symétrique de « Solar noon » est possible) ; la durée de « Solar noon » (±7,5 minutes) est une constante de SolarCore.
- Préréglages : « Duplicate » ouvre encore l’éditeur de nom, alors que « New » ne l’ouvre plus ; à homogénéiser ou à garder (la copie s’appelle « <nom> copy »).
- Préréglages : le solaire moyen n’en a pas (choix pédagogique : pousser vers le solaire vrai) ; il se choisit dans Look, ligne « Time type ». Le nom français de « Latin, switching » est à vérifier avec le catalogue de chaînes.
- Préréglages de l’utilisateur (enregistrer le réglage d’un slot) : écartés pour l’instant, « Duplicate » en tient lieu. `SlotPreset` et le format de `SlotPresets.json` pourraient servir (fichier dans Application Support).
- Réglage « Place » : une valeur « Auto » (afficher le lieu quand le slot a le sien ou quand on explore, le cacher quand il suit Home) serait l’alternative à l’activation automatique de `DialDisplay.enablePlace(for:)` ; écartée pour l’instant, car éteindre « Place » au retour à Home supprimerait un choix explicite, et les réglages de premier lancement l’activent partout. À tester en usage.
- Interfaces de gestion : les lieux mémorisés se gèrent sur place (menu contextuel et popover), les slots dans une sheet ; deux interfaces à évaluer en usage et éventuellement à unifier.
- Informations complémentaires : leur apparition et leur disparition dépendent trop des panneaux ouverts, et semblent aléatoires ; à reprendre dans un chantier distinct.
- Ligne d’identité du slot : le lieu s’y répète quand « Place » est active (il disparaît en premier quand la place manque) ; à réexaminer en usage. Son séparateur est le losange (`TitleLabel.separator`), alors que la liste de gestion et « Use as name » emploient « · » : à harmoniser, ou à garder.
- Préréglages : `readoutSeconds` n’a pas de champ ; en ajouter un, facultatif (absent = faux), si un préréglage doit allumer les secondes (schéma, décodeur, tests).
- Ordre des slots : annuler un réordonnancement (⌘Z par `UndoManager` sur Mac) ; les HIG conseillent de pouvoir annuler un dépôt.
- Ordre des slots : une ligne d’insertion selon le sens du glissement, à la place de la surbrillance de la ligne visée. Elle demande de connaître le slot glissé pendant le survol (`onDrop` ne le donne qu’au dépôt) ; à reconsidérer si la surbrillance paraît vague en usage.
- Ordre des slots : un raccourci clavier pour monter ou descendre le slot affiché (Mac) ; à vérifier contre `SlotKeyboardNavigation`. Un retour haptique au dépôt (iOS) n’est pas fait non plus.
- Ordre des slots : `reorderable()` et `reorderContainer(for:isEnabled:move:)` (iOS 27, macOS 27) remplaceraient `draggable` et `onDrop`, avec des voisins qui s’écartent ; écartés tant que le déploiement minimal est iOS 18 et macOS 15.

## 8. Publication

- Retirer `ScreenshotClock` ou le garder derrière un drapeau de compilation.
- `README.md` décrit la version 2 (mis à jour le 29 décembre 2026).
- `docs/` (guide de l’utilisateur, publié depuis `main` seulement, donc sans effet tant que `v2` n’y est pas fusionnée) décrit encore la version 1 : onglets Look, Place, Time et Display, « Main location », « dial », captures de l’ancienne interface. À réécrire (le vocabulaire est maintenant fixé), avec de nouvelles captures (`Scripts/screenshot-prep.sh`). Pages concernées : `index.md` (« Quick path »), `interface.md` (contrôles, menu « Dial », accessibilité), `dials.md` (à vérifier). Nouveautés à expliquer : les slots et leur gestion (dont leur ordre, par glisser-déposer et par « Move up » et « Move down »), la ligne « Time type », la section Home location, la ville la plus proche, l’ordre des onglets (Look, Slots, Explore, Settings), l’accordéon, l’exploration du temps (presets de dates et d’heures), « Sky condition » et « Solar noon », la ligne de date et ses quatre formats, la date sur le cadran dans la section Dial, les préréglages du menu « New » (six livrés avec l’app), les lieux mémorisés, le lieu de chaque slot et la ligne d’identité, les secondes de l’heure légale.
- Préparation des captures : `Scripts/screenshot-prep.sh`.
- Guide de l’utilisateur, deux rubriques à prévoir : **les réglages par défaut** (toutes les options et tous les choix de design *avant toute configuration* : ce que l’app montre au premier lancement, par type d’heure et par préréglage) et **tout ce qui peut être personnalisé** (le catalogue des réglages). Les valeurs par défaut vivent dans le code (`DialDisplay.firstLaunch(for:)`, `DialLook`, `SlotPresets.json`) : pour que la rubrique ne dérive pas, la produire par un petit outil (dans `Tools/`, comme `make_cities.py`) ou la faire garder par un test qui échoue quand un défaut change.


## 10. Seconde ligne d’heure : heure légale et heure solaire

**Objectif.** Clarifier la ligne qui montre une seconde heure sous la lecture numérique : lui mettre une icône qui dit de quelle heure il s’agit, rendre ses secondes facultatives, et lui donner un pendant (l’heure solaire sous un cadran légal).

**État.**

- `ClockColumn` affiche `legalTime: String?` dans un `Text(verbatim:)`, sans libellé ni icône, sous la lecture numérique. Sous un cadran solaire, deux heures proches se suivent donc sans qu’on sache laquelle est laquelle.
- `ClockScreen.legalTimeText(_:in:)` utilise un `DateFormatter` avec `timeStyle = .medium` : les secondes sont toujours affichées, et le format suit les réglages régionaux (24 h ou AM/PM).
- L’option `DialDisplay.legalTime` (« Legal time », bit 2) l’active, sauf sur le cadran légal. Hors exploration seulement : en exploration, la même chaîne devient la ligne « date, heure légale » (`ExplorationText.line`), placée sous le lieu, avec l’icône `calendar.badge.clock` (`iconSize`, `@ScaledMetric`).
- L’option « Seconds » (bit 13, `readoutSeconds`) ne concerne que la lecture numérique de l’heure légale.
- Cadran légal : aucune seconde ligne (`showLegalTime && !state.isLegalTime`).

**Décidé.**

- Une icône devant l’heure légale : `clock`, à la taille et dans le style de l’icône d’exploration (`iconSize`), en `Palette.textMid`, décorative pour VoiceOver (`accessibilityHidden`), avec un libellé « Legal time » lu avec l’heure.
- Pas de secondes pour l’heure solaire : elle repose sur des approximations (voir `Architecture/design-decisions.md`, « Les secondes de la lecture »).

**À décider d’abord.**

- *Secondes de la ligne.* Un nouveau bit de `DialDisplay` (« Seconds », en retrait sous « Legal time »), ou réutiliser `readoutSeconds` pour tout texte d’heure légale. Défaut : éteint, comme pour la lecture numérique ; cela change le comportement actuel (secondes toujours affichées), sans conséquence pour les slots existants tant que la version 2 n’est installée que chez son auteur. Un bit de plus n’exige pas d’entrée dans `SlotSettingsKeys` ; les préréglages restent éteints tant qu’un champ ne le porte pas (voir `Architecture/conventions.md`).
- *Heure solaire sous un cadran légal.* Solaire vrai (cohérent avec le choix pédagogique des préréglages) ou moyen. Piste simple : le solaire vrai, sans choix. Piste plus complète : remplacer l’interrupteur par un menu « Second time » (Off, Legal time, True solar time, Mean solar time), sur le modèle du menu « Date » (champ numérique de bits).
- *Un seul réglage pour les deux sens ou deux réglages.* Le bit 2 (`legalTime`) pourrait devenir « l’autre heure » : l’heure légale sous un cadran non légal, l’heure solaire sous un cadran légal. Sans migration, mais le nom de l’option devrait changer (`otherTime`) et son libellé s’adapter au type d’heure du slot. Alternative : un bit distinct pour l’heure solaire.
- *Exploration.* Garder la ligne « date, heure légale » telle quelle ; décider si l’heure solaire s’y ajoute.
- *VoiceOver.* L’heure change chaque seconde : lire « Legal time, HH:mm » sans les secondes, comme la lecture numérique.

**Étapes envisagées.**

1. L’icône `clock` devant l’heure légale (`ClockColumn` : `HStack` d’une icône et du texte, un seul élément VoiceOver), sans réglage ni chaîne nouvelle.
2. Les secondes facultatives : bit, `DialDisplay`, ligne en retrait dans `DisplaySettings`, `legalTimeText` (`timeStyle` `.short` ou `.medium`), chaîne, test sur le modèle de `DialDisplaySecondsTests`.
3. L’heure solaire sous un cadran légal : un second `ClockCalculator.state` (même lieu, même instant, type solaire vrai), calculé seulement si l’option est active ; texte `HH:mm` (`displayText`).
4. Documentation (`clock-screen.md`, `design-decisions.md`, tableau des bits de `slots-and-preferences.md`), catalogue de chaînes, rubrique « tout ce qui peut être personnalisé » du guide.

**Ressources.** Le second état n’est calculé que si l’option est active. Le `DateFormatter` est recréé chaque seconde, comme celui de l’heure légale et de la ligne de date : à traiter dans le chantier performance (§6).

**À lire.** `HorlogeSolaire/Clock/Screen/ClockColumn.swift` et `ClockScreen.swift` (`legalTimeText`, `content(at:)`), `HorlogeSolaire/Panels/DisplaySettings.swift`, `HorlogeSolaire/Settings/DisplayPreferences.swift`, `Architecture/clock-screen.md`, `Architecture/slots-and-preferences.md`, `Architecture/presets.md`.

## 11. Plein écran sur Mac

**Objectif.** Un mode plein écran sur Mac. À vérifier d’abord : le système l’offre peut-être déjà.

**État.** Rien dans l’app ne le désactive. `HorlogeSolaireApp` est un `WindowGroup` standard ; `ClockCommands` ajoute des commandes avec `CommandGroup(after: .toolbar)` (menu View) sans remplacer `.toolbar` ni les commandes de fenêtre. Le bouton vert, ⌃⌘F et « Enter Full Screen » du menu View devraient donc exister. La barre d’état n’est masquée que sur iOS (`hidesStatusBar`).

**À vérifier d’abord, sur Mac.**

- Le bouton vert, ⌃⌘F et le menu View > Enter Full Screen fonctionnent-ils ?
- Si oui, qu’est-ce qui manque ? La mise en page (cadran très grand, panneau latéral de 300 pt, bande du ciel, textes à tailles fixes : `@ScaledMetric` n’agit pas sur Mac) ? Ou un vrai « mode horloge » ?
- Si non : chercher ce qui l’empêche (`grep -rn "fullScreen\|windowResizability\|windowStyle" --include="*.swift" HorlogeSolaire`).

**Idées pour un mode horloge** (à évaluer, sans engagement) : masquer les contrôles dès l’entrée en plein écran, masquer le curseur après un moment d’inactivité, activer « Keep screen on » le temps du plein écran, agrandir les textes. Les HIG demandent surtout de respecter le plein écran du système : barre de menus qui se masque, Esc et ⌃⌘F pour en sortir, et des raccourcis qui continuent de fonctionner (flèches, ⌘, et ⌘I).

**Ressources.** Aucune dépense en plus : le plein écran ne change pas le calcul.

**À lire.** `HorlogeSolaire/HorlogeSolaireApp.swift`, `HorlogeSolaire/Clock/Controls/ClockCommands.swift`, `HorlogeSolaire/Clock/Screen/ClockScreen.swift` (tap, minuteries de l’interface, `hidesStatusBar`), `Architecture/clock-screen.md`.
