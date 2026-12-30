# Conventions de travail

[← Sommaire de l’architecture](../ARCHITECTURE.md)

- Petites étapes testables, une à la fois ; toute modification de fichier passe par un script Python (voir `CHANTIERS.md`, « Méthode de travail »), qui compte ses occurrences et s’arrête sans rien écrire si le compte diffère : la règle « fichier complet au-delà de trois modifications » n’a plus cours.
- Commit après chaque étape validée.
- Commentaires et noms de variables en français quand c’est un commentaire ; identifiants en anglais.
- Chaînes d’interface en anglais, traduites dans le catalogue ; apostrophes courbes dans les textes français. Les traductions sont adaptées au contexte, pas littérales.
- Quand un même mot anglais demande deux traductions (genre, sens), on utilise des clés symboliques, avec l’anglais et le français saisis dans le catalogue : par exemple `ring.transition.none` (« Aucune », durée) et `ring.upTo.none` (« Aucun », crépuscule). Le catalogue identifie un texte par son anglais : sans clé distincte, une seule traduction est possible.
- Toute évolution fonctionnelle ou esthétique est jugée sur : ergonomie et élégance, originalité et pertinence, respect des Human Interface Guidelines, règles de l’art, économie des ressources (mémoire, CPU).
- Un renommage d’identifiant ne change jamais une `rawValue` : ce sont elles qui forment les clés de préférences et les noms des instantanés.

## Ajouter une option par slot

1. Une clé dans `PrefKey` (apparence) ou un bit dans `DialDisplay` (affichage) ; bit inversé si l’option doit être active par défaut.
2. **Une entrée dans `SlotSettingsKeys.entries`**, avec le type de la valeur enregistrée. Sans elle, la duplication, la suppression et la migration des slots oublieraient l’option. `SlotSettingsKeysTests` échoue tant que son jeu d’exemple (`sample`) ne couvre pas toutes les bases. Chaque préréglage doit aussi définir la nouvelle option : un champ dans `SlotPresets.json` et dans son schéma, et la correspondance dans `SlotPresetCatalog` (voir [Les préréglages](presets.md)) ; sans cela, tous les préréglages sont rejetés (cela vaut pour une base de `SlotSettingsKeys` : un bit de plus dans `display.options` n’en ajoute pas, et reste éteint dans les préréglages tant qu’un champ ne le porte pas, comme `readoutSeconds`).
3. Le champ dans `DialLook` (et `stored(for: ClockSlot, defaults:)`), ou la propriété dans `ClockScreen`. `lookHasExactlyTheFieldsTheInventoryKnows` compte les champs de `DialLook` et échoue si l’inventaire n’a pas suivi. Les lecteurs par type d’heure (`stored(for: TimeType)`) ne servent qu’à la migration depuis la version 1 : ils n’ont pas à connaître la nouvelle option.
4. La ligne dans `SettingsPanel` ou `AppearanceSettings`, avec ses conditions d’affichage, à la place qui reflète l’ordre de la colonne de l’horloge. Chaque vue d’un onglet reçoit le slot ; donner à chacune un `.id(...)` **distinct** (par exemple `"look.\(slot.id)"` et `"display.\(slot.id)"`), car deux vues alternatives avec le même identifiant ne se remplacent pas correctement sur macOS.
5. La chaîne dans le catalogue, en anglais et en français (clé symbolique si le mot est ambigu).
6. La mention dans `docs/` et dans `README.md`.
7. Un test dans SolarCore si la règle est pure.

## Ajouter un type d’heure

1. Un cas dans `TimeType` (l’ordre des cas fixe l’ordre de la liste initiale), avec ses propriétés.
2. `TimeType.defaultTitle` (texte localisé, dans `ClockSlot+Title.swift`).
3. Les réglages de premier lancement dans `DialDisplay.firstLaunch(for:)`.
4. Un nouveau type n’apparaît pas tout seul chez les utilisateurs existants : il faut créer un slot de ce type (`ClockSlotStore.add(timeType:name:)`). La migration depuis la version 1 ne le concerne pas.

## Ajouter un slot ou en retirer

Passer par `ClockSlotStore` (`add(timeType:name:)`, `add(preset:)`, `duplicate`, `remove`, `move`, `setActive`, `rename`, `setTimeType`, `setPlace`) : il persiste la liste et gère les réglages du slot et le slot affiché. L’interface est décrite dans la sous-section suivante.

## Gérer les slots dans l’interface

L’onglet Slots (`SlotsSettings`) montre la liste des slots actifs (`ActiveSlotsList`), dans l’ordre du balayage ; un tap affiche le slot dans la fenêtre, sans fermer le panneau. Le bouton « Manage slots… » ouvre `SlotsSheet`, qui sert uniquement à gérer : la sheet n’est pas un outil de navigation, ce qui laisse la place au glisser-déposer plus tard sans geste ambigu.

- **Nom** : le nom d’un slot est un texte libre, dont l’utilisateur garde la cohérence. L’éditeur (« Rename… ») s’ouvre dans la ligne, avec un mémento « About this slot » (type d’heure, lieu du slot ou, à défaut, Home) et un bouton « Use as name » qui remplit le champ avec « type · lieu » (le lieu est raccourci par « … » au-delà de 40 caractères). Un nom vide redonne le nom par défaut du type d’heure. Les boutons de l’éditeur sont « Cancel » et « Done » (HIG des sheets : « Done » termine la tâche, même sans changement).
- **Ajout** : « New » propose les préréglages de `SlotPresets.json` (à défaut, si le fichier est illisible, les quatre types d’heure). Le slot créé porte le nom du préréglage ; aucun éditeur ne s’ouvre : la liste défile jusqu’à lui et VoiceOver annonce « Slot added » ; « Rename… » est une action volontaire. **Duplication** : la copie suit l’original, nommée « <nom> copy », et l’éditeur de nom s’ouvre aussitôt.
- **Lieu** : sous le nom, une ligne de la liste montre le type d’heure (si le slot porte un nom saisi) et le lieu du slot (s’il a le sien) : « Legal time · Tokyo » (`ClockSlot.managementSubtitle`). Un slot qui suit Home n’affiche pas de lieu.
- **Suppression** : après confirmation ; refusée pour le dernier slot et pour le seul slot actif (le menu grise l’action).
- **Ordre** : « Move up » et « Move down », grisés aux extrémités ; VoiceOver annonce la nouvelle position.
- **Plafond** : 20 slots (`ClockSlotList.maxCount`) ; « New » et « Duplicate » se grisent.
- Le présentateur de la sheet n’observe pas le magasin : seule `ActiveSlotsList` (et la sheet elle-même) lit la liste.


## Pièges SwiftUI et macOS

- **`List` dans une sheet de macOS** : le premier clic sur un `Toggle` était perdu (« Cycle detected through attribute », tableau AppKit sous-jacent). La sheet des slots utilise donc un `ScrollView` avec une `VStack`, ce qui convient pour 20 lignes au plus. Conséquence : `onMove` (propre à `List`) n’est pas disponible ; l’ordre se règle par « Move up » et « Move down », plus accessibles de toute façon.
- **Changement de slot animé** : tout ce qui dépend du slot (`slot`, `options`, `look`) change dans la même mise à jour (`ClockScreen.show(_:)`). Sinon la vue entrante est dessinée un instant avec les réglages du slot sortant.
- **Valeur d’environnement qui porte une fermeture** : `ClockScreen` est recalculé chaque seconde par son `TimelineView` et recrée la fermeture. La valeur doit se déclarer égale à elle-même (`ShowSlotAction`), sinon toutes les vues qui la lisent sont recalculées chaque seconde. `@Entry` le signale à la compilation : une fermeture, et même une classe créée dans la déclaration (`@Entry var x = Classe()`), invalide les dépendants à chaque mise à jour. Il faut une instance unique, créée ailleurs (`PanelScroller.inert` ; l’instance utilisée par `PanelFitScrolling` vient d’un `@State`), ou un type comparable.
- **Section repliable** : le contenu replié reste monté, à hauteur nulle (`PanelDisclosureStyle`) ; un `if` le détruirait avec ses saisies provisoires.
- **Défilement vers une section** : un `scrollTo` lancé au moment où une section s’ouvre et qu’une autre se ferme est calculé sur une mise en page encore en mouvement, et le panneau se place mal. On attend la fin de l’animation (250 ms), puis on vérifie que la section ouverte est toujours la même (`AppearanceSettings`, `ExploreSettings`). Le défilement ne peut pas dépasser la fin du contenu : une section courte ne remonte pas toujours jusqu’en haut.
- **Aides VoiceOver** : un verbe à la troisième personne du singulier, sans l’impératif, qui finit par un point (« Displays this slot. »).
- **Langue d’un texte qui ne vient pas du catalogue** (les noms de `SlotPresets.json`) : `Bundle.main.preferredLocalizations.first`, la langue de l’interface, et non `Locale.current` (région et formats), qui peut différer. Une variante (« fr-CH ») se replie sur la langue de base, puis sur l’anglais.
- **Clavier (iOS)** : dans la zone de saisie des lieux, la touche « return » s’appelle « Done » (`.submitLabel(.done)`) et ferme le clavier ; les boutons de la zone le ferment aussi (`hideKeyboard()`, dans `FieldStyle.swift`, sans effet sur macOS). Les panneaux défilants ferment le clavier au glissement (`.scrollDismissesKeyboard(.interactively)`, dans `PanelFitScrolling`).

## Tests

- **SolarCore** : `cd SolarCore && swift test`.
- **App** : cible `HorlogeSolaireTests` (Swift Testing, hébergée dans l’app), schéma partagé `HorlogeSolaire`. ⌘U sur My Mac, puis sur le simulateur iOS de référence, ou `xcodebuild test -scheme HorlogeSolaire -destination 'platform=macOS'`. Il n’y a pas d’intégration continue : on lance les tests avant un commit qui touche aux réglages ou au dessin.
- **Préférences** : chaque test utilise un `UserDefaults(suiteName:)` unique, supprimé à la fin ; les vrais réglages ne sont jamais touchés.
- **`@MainActor`** : les types de l’app sont isolés sur le thread principal par défaut. Tout test qui compare des valeurs de l’app (`SlotSettingValue`, par exemple) ou qui supprime un domaine de `UserDefaults` doit être `@MainActor` : sinon, avertissement de conformance isolée, et l’app hôte signale « Publishing changes from background threads » en réagissant à la notification. Un assistant `rethrows` dont le corps ne lève rien s’appelle sans `try`.
- **Slots** : `ClockSlotListTests`, `ClockSlotTests` et `LegacySlotMigrationTests` (SolarCore) ; `SlotSettingsKeysTests`, `SlotLookTests`, `ClockSlotStoreTests`, `ClockSlotStoreTimeTypeTests` et `SlotsMigrationTests` (app). Chacun utilise des `UserDefaults` isolés. `ClockSlotListTimeTypeTests` (SolarCore) couvre le changement de type d’heure d’un slot.
- **Zéro** : `ZeroPositionChoicesTests` (SolarCore) couvre les positions proposées et la position affichée (« Switching » enregistré sur un solaire de 24 h s’affiche « Bottom », comme le calcule `ClockInput`).
- **Préréglages** : `SlotPresetTests` (décodage, rejets, bits d’affichage, noms et langues), `SlotPresetsFileTests` (le vrai fichier : aucun rejet, six `id`, aller-retour par `SlotSettingsKeys`, `DialLook` et `DialDisplay`) et `ClockSlotStorePresetTests` (création d’un slot d’après un préréglage). Les tests du fichier sont stricts : une erreur d’édition, tolérée par le chargeur, les fait échouer.
- **Lieux** : `NearestCityProximityTests` (SolarCore) couvre le seuil de 5 km et l’écart de temps solaire. `PlaceListTests`, `PlaceMemoryTests`, `PlaceIdentityTests`, `ClockSlotPlaceTests` et `ClockSlotListPlaceTests` (SolarCore), `ClockSlotStorePlaceTests`, `DialDisplayPlaceTests`, `ClockSlotSubtitleTests` et `ClockSlotSummaryTests` (app) couvrent la liste des lieux, la comparaison de lieux, le lieu du slot, le sous-titre de la liste de gestion et la ligne d’identité ; `ClockStateReadoutTests` (SolarCore) et `DialDisplaySecondsTests` (app), les secondes de la lecture. La zone de saisie (`PlaceEntryZone`), les boutons de destination et la mise en page de la ligne d’identité n’ont pas de test automatique : on les vérifie à la main (champs, boutons, offre de ville, clavier sur iPhone, largeur étroite).
- **Exploration** : `DayEventsTests` (SolarCore) couvre les repères solaires du jour : Greenwich au solstice d’hiver, symétrie et heure d’été à Lausanne, minuit solaire avant 24:00 à Kolkata, nuit et jour polaires à Tromsø, lieu sans latitude, lieu invalide. La règle des presets de dates (douze mois) est dans `TimeSettings` et n’a pas de test.
- **Date et condition du ciel** : `DateLineTests` (SolarCore) couvre les valeurs brutes de `DateLineFormat`, les quatre textes en français, les éléments en anglais et la lecture dans le fuseau donné ; `ShownDateTests`, la date du jour affiché (passage d’année, retard du cadran solaire après minuit civil) ; `SkyConditionTests`, les phases de la journée dont « Solar noon » (fenêtre de ±7,5 minutes, nuit polaire).
- **Instantanés** : `DialSnapshot.render(dial:layout:instant:…)` rend un `DialView` avec `ImageRenderer`, à l’instant fixe du 21 juin 2026, 10:09:36 (heure légale de Zurich, coordonnées de Lausanne), à 240 pt et à l’échelle 2. Seul le cadran légal lit 10:09:36 ; les cadrans solaires lisent leur propre heure. Les références sont dans `HorlogeSolaireTests/Snapshots/<nom>-<plateforme>.png` et lues dans le bundle de tests. L’app étant sandboxée, un candidat est écrit dans le dossier temporaire du conteneur : on le copie à la main après contrôle visuel. Tolérance : 6/255 par canal et 0,2 % de pixels. Les références macOS sont enregistrées sur macOS 27.2.1 ; les références iOS, sur un simulateur fixe (pas un appareil réel : l’échelle et la taille d’écran changeraient le rendu). On ne les régénère qu’après un changement de dessin voulu, car chaque régénération alourdit l’historique Git.
- **Fragilité connue** : la police serif du système (chiffres) et `DialDateText` (qui suit `Calendar.current`, donc la langue du système) rendent certains éléments dépendants de la machine. Les instantanés n’affichent donc pas le jour de la semaine.
