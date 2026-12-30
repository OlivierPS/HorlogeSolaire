# Chantiers ⬩ Analog Solar Clock

Ce document liste les chantiers à venir, un par fiche, et sert de point d’entrée à chaque nouveau fil de travail. Il complète `ARCHITECTURE.md` et le dossier `Architecture/` (qui décrivent l’état du code) : ici, on décrit ce qui reste à faire, dans quel ordre et avec quelles questions ouvertes.

Mis à jour au 29 décembre 2026 (branche `v2`). À reprendre à la fin de chaque chantier : fiche terminée → la retirer d’ici et la décrire dans `Architecture/`.

Depuis la dernière mise à jour, sont terminés et décrits dans `Architecture/` : l’ordre des onglets de Settings (Look, Slots, Explore, Settings) ; Explore replié au départ, avec « Greenwich » qui remplit seulement les champs ; l’exploration du temps (presets de dates des douze prochains mois, presets d’heures légales et solaires, `DayEvents`), voir `Architecture/exploration.md` ; l’accordéon de Look et d’Explore, avec remontée du titre de la section ouverte ; la condition du ciel (« Sky condition », avec « Solar noon ») ; la date sur le cadran (section Dial) et la ligne de date sous le cadran (menu « Date » et ses quatre formats) ; les préréglages de slots (`SlotPresets.json`, menu « New »), voir `Architecture/presets.md` ; l’affichage de la position du zéro (valeur enregistrée, valeur affichée), voir `Architecture/time-types.md`. La fiche 2 (préréglages) est retirée ; les autres fiches gardent leur numéro.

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

1. Lieu par slot (fiche 3), maintenant que la gestion des slots, la zone de saisie des lieux et les préréglages sont en place.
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

## 3. Lieu par slot

**Objectif.** Permettre à un slot d’avoir son propre lieu (par exemple un cadran pour une autre ville).

**État.** `ClockSlot.place` (`PlaceRecord?`, nil = suit la Home location) est dans le modèle, mais l’écran ne l’utilise pas. La zone de saisie des lieux (`PlaceEntryZone`) est réutilisable : elle sert déjà à Explore > Place et à Settings > Home location (`Architecture/places.md`).

**Principe retenu.** Le lieu fait partie des réglages mémorisés de chaque slot. Par défaut, le slot suit la Home location (`place` nil). L’exploration d’un lieu (Explore > Place) change ce que l’horloge affiche, en temps réel, sans modifier le slot : c’est un calque temporaire. Dès que l’horloge affiche un autre lieu que celui du slot, un bouton (« Set place », nom provisoire) permet de faire de ce lieu celui du slot, et la fin de l’exploration devient « Go back to set place », généralisation de « Go home » : le slot n’affiche plus forcément le Home. On pourra aussi aller directement à un lieu mémorisé : dix mémoires sont envisagées (`PlaceMemory` en compte cinq aujourd’hui), avec une interface proche de la gestion des slots.

**À décider d’abord.** Les libellés (« Set place » dit mal « garder ce lieu pour ce slot » : « Keep this place », « Set as slot place » et « Back to slot place » sont des pistes) ; l’endroit du bouton, dans une zone qui change déjà (la ligne d’exploration sous l’horloge, ou la bannière « Exploration: … » de `PlaceSettings`) pour éviter un décalage de mise en page ; l’élargissement de `PlaceMemory` de cinq à dix mémoires sans casser le JSON (les mémoires vides sont déjà absentes) et son interface ; l’interface pour choisir le lieu d’un slot (la sheet de gestion, ou l’éditeur de nom, avec la zone de saisie) ; l’effet sur le calcul de chaque seconde (le lieu est déjà passé à `activePlace.input(...)`) et sur la mémoire ; le nom du lieu rappelé dans l’éditeur de nom du slot (« Use as name »). `TimeSettings` reçoit déjà « le lieu affiché » (`exploration ?? memory.main`, fourni par `ExploreSettings`) : le jour où le slot aura son lieu, cette seule expression changera.

**À lire.** `Architecture/places.md`, `Architecture/slots-and-preferences.md`, `Architecture/clock-screen.md`.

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
- Les mémoires de lieux (`PlaceMemoriesSection`) remplissent et affichent, alors que les boutons de remplissage de la zone de saisie remplissent seulement : à réexaminer avec le chantier « Lieu par slot ».
- Fenêtre de date sur le cadran latin : à dessiner avec un design (fiche 1) ; les fenêtres et la ligne de date sont deux réglages distincts, donc le menu de la section Dial s’ouvrira au latin le jour venu.
- Condition du ciel : la nuit n’a toujours pas de libellé (un « Solar midnight » symétrique de « Solar noon » est possible) ; la durée de « Solar noon » (±7,5 minutes) est une constante de SolarCore.
- Préréglages : « Duplicate » ouvre encore l’éditeur de nom, alors que « New » ne l’ouvre plus ; à homogénéiser ou à garder (la copie s’appelle « <nom> copy »).
- Préréglages : le solaire moyen n’en a pas (choix pédagogique : pousser vers le solaire vrai) ; il se choisit dans Look, ligne « Time type ». Le nom français de « Latin, switching » est à vérifier avec le catalogue de chaînes.
- Préréglages de l’utilisateur (enregistrer le réglage d’un slot) : écartés pour l’instant, « Duplicate » en tient lieu. `SlotPreset` et le format de `SlotPresets.json` pourraient servir (fichier dans Application Support).

## 8. Publication

- Retirer `ScreenshotClock` ou le garder derrière un drapeau de compilation.
- `README.md` décrit la version 2 (mis à jour le 29 décembre 2026).
- `docs/` (guide de l’utilisateur, publié depuis `main` seulement, donc sans effet tant que `v2` n’y est pas fusionnée) décrit encore la version 1 : onglets Look, Place, Time et Display, « Main location », « dial », captures de l’ancienne interface. À réécrire (le vocabulaire est maintenant fixé), avec de nouvelles captures (`Scripts/screenshot-prep.sh`). Pages concernées : `index.md` (« Quick path »), `interface.md` (contrôles, menu « Dial », accessibilité), `dials.md` (à vérifier). Nouveautés à expliquer : les slots et leur gestion, la ligne « Time type », la section Home location, la ville la plus proche, l’ordre des onglets (Look, Slots, Explore, Settings), l’accordéon, l’exploration du temps (presets de dates et d’heures), « Sky condition » et « Solar noon », la ligne de date et ses quatre formats, la date sur le cadran dans la section Dial, les préréglages du menu « New » (six livrés avec l’app).
- Préparation des captures : `Scripts/screenshot-prep.sh`.
