# Les lieux

[← Sommaire de l’architecture](../ARCHITECTURE.md)

Un lieu (`PlaceRecord`) a un nom facultatif, une latitude facultative, une longitude et un fuseau. L’horloge affiche l’heure du **lieu du slot** : le sien (`ClockSlot.place`) ou, s’il n’en a pas, le lieu de référence, la Home location (« Domicile » en français). Une exploration passe par-dessus, sans rien modifier.

## Le modèle (SolarCore)

- `PlaceRecord` : le lieu. `PlaceRecord.make(name:latitudeText:longitudeText:timeZoneIdentifier:)` lit une saisie et renvoie nil si elle est invalide ; `.greenwich` est le lieu de départ ; `label` et `coordinatesText` servent à l’affichage.
- `PlaceMemory` : la Home location (`main`, obligatoire, jamais vide ; `setHome` refuse un lieu invalide) et les lieux mémorisés (`places`, une `PlaceList`). `refusal(adding:)` et `add(_:)` refusent un lieu qui est la Home location (`.isHome`) ou que la liste refuse. Le JSON (schéma 2) garde la clé `main` ; un ancien enregistrement à cinq mémoires se lit encore (la Home location est reprise, les autres mémoires sont ignorées : la version 1 n’a pas été publiée, aucune migration).
- `PlaceList` et `SavedPlace` : de 0 à dix lieux mémorisés (`maxCount`), hors Home location. Un lieu mémorisé est valide et nommé (le nom sert d’étiquette au bouton), avec un identifiant `place01`, `place02`… que le compteur `nextSerial` ne réutilise jamais. `add` refuse (`AddRefusal`) un lieu invalide, sans nom, déjà présent (`PlaceRecord.isSamePlace(as:)` : le nom est ignoré, la comparaison est géographique et tolérante, pas un arrondi) ou quand la liste est pleine ; `remove` ; `rename` (refusé pour un nom vide). `sortedPlaces(locale:)` donne l’ordre d’affichage (alphabétique selon la langue, nombres comparés comme des nombres) ; l’ordre enregistré reste celui de l’ajout. La lecture du JSON est tolérante : un lieu illisible ou en double est écarté, la liste est tronquée au plafond.
- `City` et `CityIndex` : la base de villes (GeoNames, `cities15000` : 34 284 villes au 29 décembre 2026, fabriquée par `Tools/make_cities.py`, qui affiche ce nombre à la fin). `search` ignore accents, casse et traits d’union ; `nearest(latitudeDeg:longitudeDeg:)` renvoie la ville la plus proche (`NearestCity` : la ville et `distanceKm`). `GeoDistance.kilometers` calcule la distance (haversine).
- `NearestCity+Proximity` : `exactDistanceKm` (5 km), `isExact` et `solarMinutesDifference(longitudeDeg:)` (4 minutes par degré de longitude, antiméridien compris).

## Enregistrement et affichage

- `PlaceStore` (app) lit et écrit la `PlaceMemory` en JSON sous la clé `place.memory`. Au premier lancement, le lieu est Greenwich, sans demander la localisation. L’ancien format à un seul lieu (`clock.settings`) est lu une fois pour migrer.
- `ClockScreen` tient la mémoire, le lieu exploré (`exploration`) et la date explorée (`timeExploration`) ; ces deux derniers sont temporaires et jamais enregistrés. Voir [L’exploration](exploration.md).
- S’y rendre : `PlaceSettings.go(to:)` affiche un lieu en exploration. Home est un lieu comme un autre : s’y rendre pendant une exploration la continue (lignes dorées, lieu en or, pas de saut de mise en page) ; on n’en sort que par le bouton de retour sous l’horloge. Hors exploration, se rendre au lieu du slot, où l’on est déjà, ne fait rien.
- Le lieu d’un slot : voir la section suivante.

## Le lieu du slot

- `ClockSlot.place` (`PlaceRecord?`) : nil, le slot suit la Home location (changer Home le fait suivre) ; sinon c’est son propre lieu, une **copie** : renommer ou retirer ensuite le lieu mémorisé ne le touche pas. `ClockSlot.resolvedPlace(home:)` donne le lieu au repos. `ClockSlotList.setPlace(_:id:)` (refusé pour un lieu invalide ou un identifiant inconnu) et `ClockSlotStore.setPlace(_:id:)` l’écrivent ; dupliquer un slot copie son lieu ; les préréglages ne portent pas de lieu.
- `ClockScreen.activePlace` vaut `exploration ?? slot.resolvedPlace(home: memory.main)` : c’est le lieu de tous les calculs, du fuseau de « Today » et du nom affiché. Le lieu du slot (`slotPlace`) est aussi passé à `ExploreSettings`, qui le donne à `PlaceSettings` et à `TimeSettings`.
- **Use for this slot** (bouton sous l’horloge, proposé quand le lieu exploré n’est pas celui du slot) : `ClockScreen.useExplorationForSlot()`. Si le lieu exploré est Home, le slot repasse à nil (il suit de nouveau Home) ; sinon il reçoit ce lieu, et son option « Place » est activée (`DialDisplay.enablePlace(for:)`, qui n’écrit rien si elle l’est déjà). L’exploration prend fin dans la même transaction que la mise à jour du slot affiché : l’horloge ne passe pas par l’ancien lieu. Le retour à Home n’éteint pas « Place » : un réglage « Place : Auto » est noté dans `CHANTIERS.md`.
- **Back to slot place** met fin à l’exploration. Les trois boutons de sortie (avec « Back to now ») se placent côte à côte, ou l’un sous l’autre quand la largeur manque (`ViewThatFits`).
- Le lieu du slot se reconnaît à l’épingle : sur son bouton de destination (`PlaceShortcuts`), et devant son nom sous l’horloge (`PlaceLabel`, quand le slot a son propre lieu ; le nom est en 20 pt, demi-gras). En exploration, le nom est en or, avec des jumelles.

## Les destinations d’Explore > Place

`PlaceSettings` présente les destinations (`PlaceShortcuts`) : Home en tête (icône maison), puis les lieux mémorisés dans l’ordre de `sortedPlaces()`, sur des colonnes égales (`EqualColumnsLayout`). Un bouton affiche le lieu en exploration ; celui du lieu affiché a un contour doré, une graisse plus forte et le trait « sélectionné » pour VoiceOver. La gestion se fait sur place, sans sheet : un menu contextuel sur un lieu mémorisé propose « Rename… » (popover `RenamePlaceView`, ouvert après un délai de 50 ms, sinon le menu qui se ferme l’écarte) et « Remove » ; VoiceOver a les mêmes actions. Sans lieu mémorisé, une ligne l’explique. « Other place… » ouvre `OtherPlaceSheet`.

Quand le lieu exploré est valide, nommé, ni Home ni déjà mémorisé (`memory.refusal(adding:) == nil`), le message d’exploration (« this slot’s place » ou « a different place ») offre « Add to places ». Greenwich n’est qu’un bouton de remplissage de la saisie : Home est le seul lieu livré.

## La feuille « Other place… »

`OtherPlaceSheet` contient la zone de saisie. « Go » affiche le lieu et ferme la feuille ; « Add to places » (`PlaceEntryAdd`) est à côté, mémorise sans changer l’horloge et laisse la feuille ouverte ; ses messages donnent la raison d’un refus (liste pleine, lieu déjà dans la liste, déjà Home, nom manquant). La saisie (`PlaceDraft`) appartient à `PlaceSettings` : elle survit à la fermeture. « My location » n’est pas proposé dans cette feuille (`offersMyLocation: false`). Sur iOS, la feuille a deux hauteurs (moyenne et grande) pour laisser voir l’horloge.

## La zone de saisie

`PlaceEntryZone` (avec `PlaceDraft`) est la zone de saisie : nom, latitude, longitude, fuseau, boutons de remplissage et bouton d’action. Rien n’agit sur l’horloge tant qu’on n’appuie pas sur ce dernier. `PlaceEntryAction` en fixe le sens :

- `.go` : « Go » affiche le lieu sur l’horloge, sans rien enregistrer (Explore > Place, feuille `OtherPlaceSheet` ouverte par « Other place… » ; « Add to places » (`PlaceEntryAdd`), à côté, mémorise sans changer l’horloge).
- `.save` : « Save » enregistre la saisie comme Home location (Settings, `HomeLocationSettings`, dans une section ouvrable de `AppSettings`). Le brouillon se remplit depuis la Home location à l’apparition de la section et chaque fois que celle-ci change.

Les boutons de remplissage écrasent la saisie ; les champs qu’ils changent clignotent. Aucun n’agit sur l’horloge, « Greenwich » compris : seul le bouton d’action le fait. Les destinations (`PlaceShortcuts`), elles, affichent le lieu, et la saisie le reprend. « Greenwich », « My location » et « Cities… » sont toujours proposés ; « Find nearby city » et « Use device time zone » ne le sont que si les coordonnées ont été changées à la main depuis le dernier remplissage (`PlaceDraft.coordinatesEditedByHand`). « My location » fait une seule requête de position (`LocationFetcher.current()`), jamais de suivi ; le texte d’autorisation (`InfoPlist.xcstrings`) précise qu’elle n’a lieu qu’à l’appui du bouton.

### Ville la plus proche

« Find nearby city » et « My location » cherchent la ville la plus proche dans la base embarquée, sans accès réseau, et **gardent les coordonnées**. Ce qui suit dépend de la distance (`NearestCity.exactDistanceKm`, 5 km).

| Action | Nom | Coordonnées | Fuseau |
| --- | --- | --- | --- |
| Cities… | ville exacte | de la ville | de la ville |
| Find nearby city, ville à 5 km ou moins | la ville | conservées | de la ville |
| My location, ville à 5 km ou moins | la ville | de l’appareil | de l’appareil |
| My location, ville plus loin | vide | de l’appareil | de l’appareil |
| Find nearby city, ville plus loin | inchangé | conservées | inchangé |
| Use this city (offre) | ville exacte | de la ville | de la ville |
| Use its name (offre) | « (ville) » | inchangées | inchangé |
| Use its time zone (offre) | inchangé | inchangées | de la ville |

Au-delà de 5 km, un message neutre (`CityOffer`) donne la distance, dans l’unité de la langue de l’utilisateur (km ou miles, `Measurement` avec l’usage `.road`, sans décimale sauf sous 10 km) et l’écart de temps solaire en minutes (ou « presque la même » sous une demi-minute). Trois boutons laissent choisir, dans cet ordre : « Use this city », « Use its name » et « Use its time zone ». Le nom est écrit entre parenthèses, car ce n’est pas le nom exact du lieu ; un bouton déjà appliqué est grisé. Le message disparaît dès que les coordonnées changent (`findAnchor`).

Le fuseau de « My location » est celui de l’appareil : il n’y a pas de géocodage inverse, pour économiser le réseau (voir [Décisions de conception](design-decisions.md)).

## Clavier sur iPhone et iPad

La touche « return » des champs s’appelle « Done » et ferme le clavier ; les boutons de la zone le ferment aussi, et le glissement du panneau (voir [Conventions de travail](conventions.md), « Pièges SwiftUI et macOS »).

## Tests

`NearestCityProximityTests` (SolarCore) couvre le seuil de 5 km et l’écart de temps solaire. `PlaceListTests`, `PlaceMemoryTests` et `PlaceIdentityTests` (SolarCore) couvrent la liste des lieux mémorisés, la mémoire et la comparaison de lieux ; `ClockSlotPlaceTests` et `ClockSlotListPlaceTests` (SolarCore), `ClockSlotStorePlaceTests` et `DialDisplayPlaceTests` (app) couvrent le lieu du slot. La zone de saisie et les boutons de destination n’ont pas de test automatique : on les vérifie à la main.
