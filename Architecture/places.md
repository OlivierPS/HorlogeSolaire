# Les lieux

[← Sommaire de l’architecture](../ARCHITECTURE.md)

Un lieu (`PlaceRecord`) a un nom facultatif, une latitude facultative, une longitude et un fuseau. L’horloge affiche l’heure du **lieu de référence**, la Home location (« Domicile » en français), sauf pendant une exploration.

## Le modèle (SolarCore)

- `PlaceRecord` : le lieu. `PlaceRecord.make(name:latitudeText:longitudeText:timeZoneIdentifier:)` lit une saisie et renvoie nil si elle est invalide ; `.greenwich` est le lieu de départ ; `label` et `coordinatesText` servent à l’affichage.
- `PlaceMemory` : cinq mémoires (`PlaceRegister` : `main`, `second`, `third`, `fourth`, `fifth`). Seule `main`, la Home location, est obligatoire et ne peut pas être vidée. `save(_:in:)` refuse un lieu invalide. Les mémoires vides sont absentes du JSON, ce qui garde lisible l’ancien format à trois mémoires.
- `City` et `CityIndex` : la base de villes (GeoNames, `cities15000` : 34 284 villes au 29 décembre 2026, fabriquée par `Tools/make_cities.py`, qui affiche ce nombre à la fin). `search` ignore accents, casse et traits d’union ; `nearest(latitudeDeg:longitudeDeg:)` renvoie la ville la plus proche (`NearestCity` : la ville et `distanceKm`). `GeoDistance.kilometers` calcule la distance (haversine).
- `NearestCity+Proximity` : `exactDistanceKm` (5 km), `isExact` et `solarMinutesDifference(longitudeDeg:)` (4 minutes par degré de longitude, antiméridien compris).

## Enregistrement et affichage

- `PlaceStore` (app) lit et écrit la `PlaceMemory` en JSON sous la clé `place.memory`. Au premier lancement, le lieu est Greenwich, sans demander la localisation. L’ancien format à un seul lieu (`clock.settings`) est lu une fois pour migrer.
- `ClockScreen` tient la mémoire, le lieu exploré (`exploration`) et la date explorée (`timeExploration`) ; ces deux derniers sont temporaires et jamais enregistrés. Voir [L’exploration](exploration.md).
- S’y rendre : aller à la Home location met fin à l’exploration (`PlaceSettings.go(to:)`).
- `ClockSlot.place` est prévu dans le modèle (un slot qui aurait son propre lieu) mais l’écran ne l’utilise pas encore.

## La zone de saisie

`PlaceEntryZone` (avec `PlaceDraft`) est la zone de saisie : nom, latitude, longitude, fuseau, boutons de remplissage et bouton d’action. Rien n’agit sur l’horloge tant qu’on n’appuie pas sur ce dernier. `PlaceEntryAction` en fixe le sens :

- `.go` : « Go » affiche le lieu sur l’horloge, sans rien enregistrer (Explore > Place, `PlaceSettings`, avec les mémoires de `PlaceMemoriesSection`).
- `.save` : « Save » enregistre la saisie comme Home location (Settings, `HomeLocationSettings`, dans une section ouvrable de `AppSettings`). Le brouillon se remplit depuis la Home location à l’apparition de la section et chaque fois que celle-ci change.

Les boutons de remplissage écrasent la saisie ; les champs qu’ils changent clignotent. Aucun n’agit sur l’horloge, « Greenwich » compris : seul le bouton d’action le fait. Les mémoires de lieux (`PlaceMemoriesSection`), elles, sont des raccourcis : elles remplissent et affichent. « Greenwich », « My location » et « Cities… » sont toujours proposés ; « Find nearby city » et « Use device time zone » ne le sont que si les coordonnées ont été changées à la main depuis le dernier remplissage (`PlaceDraft.coordinatesEditedByHand`). « My location » fait une seule requête de position (`LocationFetcher.current()`), jamais de suivi ; le texte d’autorisation (`InfoPlist.xcstrings`) précise qu’elle n’a lieu qu’à l’appui du bouton.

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

`NearestCityProximityTests` (SolarCore) couvre le seuil de 5 km et l’écart de temps solaire. La zone de saisie n’a pas de test automatique : on la vérifie à la main.
