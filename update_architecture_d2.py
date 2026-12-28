#!/usr/bin/env python3
"""D2 : met à jour le contenu d’ARCHITECTURE.md et d’Architecture/*.md, et crée Architecture/places.md.
À lancer à la racine du dépôt. Tout ou rien : si une ancre manque, rien n’est écrit."""
import os
import sys

PLACES_MD = """# Les lieux

[← Sommaire de l’architecture](../ARCHITECTURE.md)

Un lieu (`PlaceRecord`) a un nom facultatif, une latitude facultative, une longitude et un fuseau. L’horloge affiche l’heure du **lieu de référence**, la Home location (« Domicile » en français), sauf pendant une exploration.

## Le modèle (SolarCore)

- `PlaceRecord` : le lieu. `PlaceRecord.make(name:latitudeText:longitudeText:timeZoneIdentifier:)` lit une saisie et renvoie nil si elle est invalide ; `.greenwich` est le lieu de départ ; `label` et `coordinatesText` servent à l’affichage.
- `PlaceMemory` : cinq mémoires (`PlaceRegister` : `main`, `second`, `third`, `fourth`, `fifth`). Seule `main`, la Home location, est obligatoire et ne peut pas être vidée. `save(_:in:)` refuse un lieu invalide. Les mémoires vides sont absentes du JSON, ce qui garde lisible l’ancien format à trois mémoires.
- `City` et `CityIndex` : la base de villes (GeoNames, `cities15000`, fabriquée par `Tools/make_cities.py`). `search` ignore accents, casse et traits d’union ; `nearest(latitudeDeg:longitudeDeg:)` renvoie la ville la plus proche (`NearestCity` : la ville et `distanceKm`). `GeoDistance.kilometers` calcule la distance (haversine).
- `NearestCity+Proximity` : `exactDistanceKm` (5 km), `isExact` et `solarMinutesDifference(longitudeDeg:)` (4 minutes par degré de longitude, antiméridien compris).

## Enregistrement et affichage

- `PlaceStore` (app) lit et écrit la `PlaceMemory` en JSON sous la clé `place.memory`. Au premier lancement, le lieu est Greenwich, sans demander la localisation. L’ancien format à un seul lieu (`clock.settings`) est lu une fois pour migrer.
- `ClockScreen` tient la mémoire, le lieu exploré (`exploration`) et la date explorée (`timeExploration`) ; ces deux derniers sont temporaires et jamais enregistrés.
- S’y rendre : aller à la Home location met fin à l’exploration (`PlaceSettings.go(to:)`).
- `ClockSlot.place` est prévu dans le modèle (un slot qui aurait son propre lieu) mais l’écran ne l’utilise pas encore.

## La zone de saisie

`PlaceEntryZone` (avec `PlaceDraft`) est la zone de saisie : nom, latitude, longitude, fuseau, boutons de remplissage et bouton d’action. Rien n’agit sur l’horloge tant qu’on n’appuie pas sur ce dernier. `PlaceEntryAction` en fixe le sens :

- `.go` : « Go » affiche le lieu sur l’horloge, sans rien enregistrer (Explore > Place, `PlaceSettings`, avec les mémoires de `PlaceMemoriesSection`). « Greenwich » remplit puis affiche.
- `.save` : « Save » enregistre la saisie comme Home location (Settings, `HomeLocationSettings`, dans une section ouvrable de `AppSettings`). « Greenwich » remplit seulement. Le brouillon se remplit depuis la Home location à l’apparition de la section et chaque fois que celle-ci change.

Les boutons de remplissage écrasent la saisie ; les champs qu’ils changent clignotent. « Greenwich », « My location » et « Cities… » sont toujours proposés ; « Find nearby city » et « Use device time zone » ne le sont que si les coordonnées ont été changées à la main depuis le dernier remplissage (`PlaceDraft.coordinatesEditedByHand`). « My location » fait une seule requête de position (`LocationFetcher.current()`), jamais de suivi ; le texte d’autorisation (`InfoPlist.xcstrings`) précise qu’elle n’a lieu qu’à l’appui du bouton.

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
"""

DECISIONS_APPEND = """
- **Le type d’heure d’un slot se change dans Look.** Une ligne « Time type » se trouve en tête de Look, et non une section : le choix le plus structurant d’un slot ne se cache pas dans un repli, et le mot « Time » désigne déjà, dans Explore, la date et l’heure explorées. Changer de type ne réinitialise rien : les réglages restent sous les clés du slot, ceux qui n’ont pas de sens pour le nouveau type sont ignorés par le code (pas supprimés), et revenir au type précédent retrouve tout (`ClockSlotList.setTimeType`, `ClockSlotStore.setTimeType`). Le nom saisi est conservé ; un slot sans nom suit le type. Pas de confirmation : l’effet est visible et réversible. Avec plusieurs designs, le design du slot devra rester s’il supporte le nouveau type, sinon céder la place au design par défaut de ce type (voir `CHANTIERS.md`).
- **Lieu de référence : « Home location ».** Le mot est celui d’Apple (Plans, Météo, Maison) et distingue le lieu stable de « My location », la position actuelle de l’appareil. Il remplace « Main location » dans l’interface (« Domicile » en français) ; l’identifiant du code reste `PlaceRegister.main`.
- **Ville la plus proche : informer, ne pas décider.** « Find nearby city » et « My location » gardent les coordonnées. À 5 km ou moins, la ville tient lieu du lieu : son nom est repris sans rien demander. Au-delà, un message donne la distance et l’écart de temps solaire, et l’utilisateur choisit entre trois boutons ; le nom repris est mis entre parenthèses, car il n’est pas exact. Aucun seuil arbitraire de « ville acceptable ». Détails dans [Les lieux](places.md).
- **Une zone de saisie, deux usages.** `PlaceEntryZone` sert Explore > Place (« Go », rien n’est enregistré) et Settings > Home location (« Save »). Cette dernière est une section ouvrable de l’onglet, pas une sheet : une sheet obligerait « Cities… » à en ouvrir une seconde.
"""

EDITS = {
    "ARCHITECTURE.md": [
        ("la refonte du panneau Settings en quatre onglets et la gestion des slots dans l’interface.",
         "la refonte du panneau Settings en quatre onglets, la gestion des slots dans l’interface, le changement de type d’heure d’un slot, la zone de saisie des lieux (ville la plus proche) et la section Home location de Settings.", 1),
        ("`PlaceRecord`, `SkyRing`, `LatinHour`, `ClockSlot`",
         "`PlaceRecord`, `PlaceMemory`, `City`, `CityIndex` et `NearestCity`, `GeoDistance`, `CoordinateParser`, `SkyRing`, `LatinHour`, `ClockSlot`", 1),
        ("sheet de gestion des slots (`SlotsSheet`) ; section ouvrable",
         "sheet de gestion des slots (`SlotsSheet`) ; section Home location de l’onglet Settings (`AppSettings`, `HomeLocationSettings`) ; section ouvrable", 1),
        ("| `HorlogeSolaire/Place` | Lieux : catalogue de villes, recherche, saisie, mémoires (`PlaceStore`), localisation |",
         "| `HorlogeSolaire/Place` | Lieux : catalogue de villes (`CityCatalog`), recherche (`CitySearchView`), zone de saisie (`PlaceEntryZone`, `PlaceDraft`), mémoires (`PlaceStore`, `PlaceMemoriesSection`), localisation (`LocationFetcher`) ; voir [Les lieux](Architecture/places.md) |", 1),
        ("| [L’écran principal](Architecture/clock-screen.md) | L’écran principal, les panneaux, la navigation |",
         "| [L’écran principal](Architecture/clock-screen.md) | L’écran principal, les panneaux, la navigation |\n| [Les lieux](Architecture/places.md) | Le lieu de référence (Home location), la zone de saisie, la ville la plus proche, le clavier |", 1),
        ("Restent : la section Time de Look (changer le type d’heure d’un slot), Settings > Home location, les préréglages,",
         "Restent : les préréglages,", 1),
    ],
    "Architecture/clock-screen.md": [
        ("Settings → Look comporte quatre sections ouvrables :",
         "Settings → Look commence par la ligne « Time type » (le type d’heure du slot affiché, voir les [décisions de conception](design-decisions.md)), puis comporte quatre sections ouvrables :", 1),
        ("`PlaceStore` garde trois mémoires, dont le lieu de référence (Home location).",
         "`PlaceMemory` compte cinq mémoires de lieux, enregistrées par `PlaceStore`, dont le lieu de référence (Home location) ; voir [Les lieux](places.md).", 1),
        ("et Settings (réglages de toute l’app).",
         "et Settings (réglages de toute l’app : la section Home location, Black background, Keep screen on).", 1),
        ("Les sections ouvrables de Look et d’Explore (`PanelDisclosureStyle`)",
         "Les sections ouvrables de Look, d’Explore et de Settings (`PanelDisclosureStyle`)", 1),
    ],
    "Architecture/conventions.md": [
        ("(`add`, `duplicate`, `remove`, `move`, `setActive`, `rename`) : il persiste",
         "(`add`, `duplicate`, `remove`, `move`, `setActive`, `rename`, `setTimeType`) : il persiste", 1),
        ("- **Aides VoiceOver** : un verbe à la troisième personne du singulier, sans l’impératif, qui finit par un point (« Displays this slot. »).",
         "- **Aides VoiceOver** : un verbe à la troisième personne du singulier, sans l’impératif, qui finit par un point (« Displays this slot. »).\n- **Clavier (iOS)** : dans la zone de saisie des lieux, la touche « return » s’appelle « Done » (`.submitLabel(.done)`) et ferme le clavier ; les boutons de la zone le ferment aussi (`hideKeyboard()`, dans `FieldStyle.swift`, sans effet sur macOS). Les panneaux défilants ferment le clavier au glissement (`.scrollDismissesKeyboard(.interactively)`, dans `PanelFitScrolling`).", 1),
        ("`SlotSettingsKeysTests`, `SlotLookTests`, `ClockSlotStoreTests` et `SlotsMigrationTests` (app). Chacun utilise des `UserDefaults` isolés.",
         "`SlotSettingsKeysTests`, `SlotLookTests`, `ClockSlotStoreTests`, `ClockSlotStoreTimeTypeTests` et `SlotsMigrationTests` (app). Chacun utilise des `UserDefaults` isolés. `ClockSlotListTimeTypeTests` (SolarCore) couvre le changement de type d’heure d’un slot.\n- **Lieux** : `NearestCityProximityTests` (SolarCore) couvre le seuil de 5 km et l’écart de temps solaire. La zone de saisie (`PlaceEntryZone`) n’a pas de test automatique : on la vérifie à la main (champs, boutons, offre de ville, clavier sur iPhone).", 1),
    ],
    "Architecture/slots-and-preferences.md": [
        ("`add`, `duplicate`, `remove`, `move`, `setActive`, `rename`, `next(after:)`",
         "`add`, `duplicate`, `remove`, `move`, `setActive`, `rename`, `setTimeType`, `next(after:)`", 1),
    ],
    "Architecture/design-decisions.md": [
        ("Un test le garantit (voir [Pour la suite](../ARCHITECTURE.md)).",
         "Un test le garantit (`SlotLookTests` ; voir les [conventions](conventions.md), section « Tests »).", 1),
        ("(voir « Gérer les slots dans l’interface »)",
         "(voir [Gérer les slots dans l’interface](conventions.md))", 1),
        ("Les sections de Look et d’Explore s’ouvrent et se ferment ;",
         "Les sections de Look, d’Explore et de Settings (Home location) s’ouvrent et se ferment ;", 1),
    ],
    "Architecture/glossary.md": [
        ("| Existe ; section Settings à venir |",
         "| Existe (`PlaceMemory.main`) ; section Home location de l’onglet Settings |\n| **Memory** | Mémoire | Un des cinq emplacements de lieux enregistrés (`PlaceRegister`) : le premier est la Home location, les autres s’appellent Location 2 à 5. | Existe |", 1),
        ("| Existe (`TimeType`) |",
         "| Existe (`TimeType`) ; se change dans Look (ligne « Time type ») |", 1),
        ("Le mot « slot » a aussi servi pour les trois mémoires de lieux (`PlaceMemory`)",
         "Le mot « slot » a aussi servi pour les mémoires de lieux (`PlaceMemory`, aujourd’hui cinq)", 1),
        ("(voir « Gérer les slots dans l’interface »)",
         "(voir [Gérer les slots dans l’interface](conventions.md))", 1),
    ],
}


def main():
    if not os.path.exists("ARCHITECTURE.md") or not os.path.isdir("Architecture"):
        sys.exit("ARCHITECTURE.md ou Architecture/ introuvable : lancer ce script depuis la racine du dépôt.")
    if os.path.exists("Architecture/places.md"):
        sys.exit("Architecture/places.md existe déjà. Rien n’a été écrit.")
    paths = ["ARCHITECTURE.md"]
    for name in sorted(os.listdir("Architecture")):
        if name.endswith(".md"):
            paths.append("Architecture/" + name)
    texts = {}
    for path in paths:
        with open(path, encoding="utf-8") as handle:
            texts[path] = handle.read()
    original = dict(texts)
    errors = []

    swept = {}
    for path in paths:
        if path.endswith("glossary.md"):
            continue
        text = texts.get(path)
        count = text.count("Main location") + text.count("main location")
        if count:
            swept[path] = count
            texts[path] = text.replace("Main location", "Home location").replace("main location", "home location")

    for path, edits in EDITS.items():
        if path not in texts:
            errors.append(path + " : fichier introuvable")
            continue
        for old, new, expected in edits:
            found = texts.get(path).count(old)
            if found != expected:
                errors.append(path + " : " + str(found) + " occurrence(s) de « " + old[:70] + "… », attendu " + str(expected))
            else:
                texts[path] = texts.get(path).replace(old, new)

    if "Architecture/design-decisions.md" in texts:
        texts["Architecture/design-decisions.md"] = texts.get("Architecture/design-decisions.md").rstrip("\n") + "\n" + DECISIONS_APPEND

    if errors:
        print("Ancres introuvables :")
        for line in errors:
            print("  -", line)
        sys.exit("Rien n’a été écrit.")

    changed = 0
    for path in paths:
        if texts.get(path) != original.get(path):
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(texts.get(path))
            changed += 1
    with open("Architecture/places.md", "w", encoding="utf-8") as handle:
        handle.write(PLACES_MD)
    print("Fichiers modifiés :", changed, "; fichier créé : Architecture/places.md")
    for path, count in swept.items():
        print("  « Main location » remplacé", count, "fois dans", path)


if __name__ == "__main__":
    main()
