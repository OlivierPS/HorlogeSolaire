#!/usr/bin/env python3
"""D3 : réécrit CHANTIERS.md et retire de ARCHITECTURE.md les sections provisoires (§9 et §10).
À lancer à la racine du dépôt. Tout ou rien : si une ancre manque, rien n’est écrit."""
import os
import sys

CHANTIERS_MD = r"""# Chantiers ⬩ Analog Solar Clock

Ce document liste les chantiers à venir, un par fiche, et sert de point d’entrée à chaque nouveau fil de travail. Il complète `ARCHITECTURE.md` et le dossier `Architecture/` (qui décrivent l’état du code) : ici, on décrit ce qui reste à faire, dans quel ordre et avec quelles questions ouvertes.

Mis à jour au 28 décembre 2026 (branche `v2`). À reprendre à la fin de chaque chantier : fiche terminée → la retirer d’ici et la décrire dans `Architecture/`.

Depuis la dernière mise à jour, sont terminés et décrits dans `Architecture/` : les slots (modèle, magasin, migration) et leur gestion dans l’interface, le changement de type d’heure d’un slot (ligne « Time type » de Look), la zone de saisie des lieux avec la ville la plus proche, et la section Home location de l’onglet Settings.

## Socle commun

### Projet

- App SwiftUI pour macOS, iOS et iPadOS : une horloge analogique qui affiche l’heure solaire, avec différents cadrans.
- Dépôt GitHub `OlivierPS/HorlogeSolaire`, branche `v2` ; dépôt local `/Volumes/SSD 103/GitHub/HorlogeSolaire`.
- Deux couches : `SolarCore` (paquet Swift sans interface : calculs, modèles, formats, tests) et `HorlogeSolaire` (app). Dossiers de l’app : `Clock` (écran), `Panels` (panneaux latéraux), `Place` (lieux), `Settings` (préférences, slots, migrations), `Dial` (dessin), `Theme`. Autres : `Tools/make_cities.py`, `Scripts/`, `docs/` (guide de l’utilisateur, MkDocs, publié) et `Architecture/` (documentation du code, non publiée).
- L’état du code est celui du dernier commit de `v2` : le consulter par le connecteur GitHub (historique et fichiers), pas de mémoire.

### Méthode de travail

- Répondre en français ; chaînes d’interface et commandes en anglais ; apostrophe typographique `’` ; titres Markdown décalés d’un niveau (ne pas commencer par H2).
- À chaque demande touchant à la fonction ou à l’esthétique, donner ses réflexions et appréciations sur : l’ergonomie et l’élégance de l’interface, l’originalité et la pertinence des changements, le respect des *Human Interface Guidelines*, les règles de l’art, l’économie de ressources (mémoire, CPU).
- Méthode « pas à pas » : de petites étapes testables, une à la fois. Annoncer les fichiers touchés avant chaque étape et attendre le feu vert. Au-delà de trois modifications dans un fichier, donner le fichier en entier. Donner la commande de commit à la fin d’une étape validée.
- Ne rien casser de ce qui fonctionne : tests (⌘U sur My Mac, puis sur le simulateur iOS de référence), instantanés sans régénération, un tour rapide de l’app.
- Un renommage d’identifiant ne change jamais une `rawValue` : elles forment les clés de préférences et les noms des instantanés.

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

### Prompt de reprise (modèle)

> Reprends le chantier « NOM » du projet Horloge solaire. Lis `CHANTIERS.md` (socle commun et fiche « NOM »), puis `ARCHITECTURE.md` (sommaire) et les documents de `Architecture/` indiqués par la fiche, avec les fichiers cités. Donne-moi d’abord tes réflexions (ergonomie, HIG, règles de l’art, ressources) et un découpage en petites étapes testables. Ne modifie aucun fichier avant mon feu vert.

## Ordre conseillé

1. Vocabulaire (fiche 1) : « Dial » dans l’interface et le code. Court, et il vaut mieux le faire avant les designs.
2. Préréglages (fiche 3) et lieu par slot (fiche 4), maintenant que la gestion des slots et la zone de saisie des lieux sont en place.
3. Designs : moteur (fiche 2), indépendant, mais plus gros ; l’interface de gestion laisse déjà de la place au choix d’un design.
4. Nettoyage (fiche 5), tests et intégration continue (fiche 6), performance (fiche 7), évolutions (fiche 8) et publication (fiche 9), au fil de l’eau.

## 1. Vocabulaire : dial, slot, type d’heure

**Objectif.** Faire coïncider le vocabulaire du code et de l’interface avec le lexique (`Architecture/glossary.md`) : *Dial* est l’objet qu’on lit (design, aiguilles, mise en page), *Time type* ce qu’il affiche, *Slot* l’entrée que l’on parcourt.

**État.** La liste « Active dials » a disparu avec la gestion des slots. Le mot « dial » désigne encore un slot ou un type d’heure à plusieurs endroits : `ClockScreen.dial`, `DialControls`, `ClockCommands` (menu « Dial », « Next Dial », « Previous Dial »), les actions VoiceOver « Next Dial » et « Previous Dial » de `DialArea`, `ClockInput.init(…dial:layout:)`, `LegacyDialMigration`, la ligne « Dial: » en tête de Look, des commentaires.

**À décider d’abord.** Les mots de l’interface en anglais et leur traduction (le catalogue identifie un texte par son anglais : clés symboliques si un même mot demande deux traductions). Règle déjà posée : ce qui est affiché s’appelle un slot, jamais « clock » ni « horloge », sauf en exploration. Un renommage d’identifiant ne change jamais une `rawValue`. À faire en étapes séparées d’un seul type de renommage chacune.

**À lire.** `Architecture/glossary.md`, `Architecture/clock-screen.md`, `Architecture/design-decisions.md` ; les fichiers cités ci-dessus.

## 2. Designs : moteur

**Objectif.** Séparer ce qu’on affiche (le quoi et le quand) de la manière de le dessiner, pour offrir plusieurs designs, jeux d’aiguilles et variantes.

**État.** Le slot stocke `designID` (défaut `classic00`), `handsID` (`nil` = jeu par défaut du design) et `variantID` (défaut `default`), mais le dessin les ignore. `HandStyle` (`clock.handStyle`, Dauphine ou Breguet) est encore en usage et sera remplacé par le jeu d’aiguilles. Le dessin actuel est `DialView` (un `Canvas` de 400 unités) et `DialPainter`.

**Notions du lexique.**

- *Design* : le dessin choisi dans un catalogue ; bitmap ou dessiné ; il déclare les mises en page qu’il supporte (12 h ou 24 h, nombre d’aiguilles, positions du zéro).
- *Variante* : le jeu de couleurs de jour d’un design. *Variante nuit* : sa contrepartie facultative, affichée quand `DialPhase` vaut `night` ; certains designs l’ont d’emblée, d’autres la recevront plus tard ; **règle de repli quand elle manque : à décider**.
- Le nombre d’aiguilles dépend du design ; seul le latin impose toujours un index unique. Les échelles de graduations (`tickScale`) relèveront du design (`Architecture/drawing.md`).

**Design par défaut pour chaque type d’heure.** Tous les designs ne conviennent pas à tous les types d’heure. Aujourd’hui, changer le type d’heure d’un slot change aussi le cadran, puisqu’il n’y a qu’un design. Avec plusieurs designs, `ClockSlotList.setTimeType` devra garder le design du slot s’il supporte le nouveau type (mises en page déclarées), sinon prendre le design par défaut de ce type ; l’interface devra le dire.

**À faire en premier.** Vérifier que le code sépare bien le « quoi et quand » (`ClockState`, anneau du ciel, bande, indications : des données complémentaires au temps affiché) du « comment » (le dessin). L’anneau du ciel et les indications sont des données, pas un design.

**À décider d’abord.** Format du catalogue de designs ; chargement paresseux (mémoire) ; comment un design déclare ses capacités ; où choisir le design dans l’interface des slots ; compatibilité avec les instantanés de tests.

**À lire.** `Architecture/time-types.md`, `Architecture/drawing.md`, `Architecture/glossary.md` ; `HorlogeSolaire/Dial/` ; `HorlogeSolaire/Theme/` ; `SolarCore/Sources/SolarCore/Model/ClockSlot.swift`.

## 3. Préréglages (*presets*)

**Objectif.** Créer un slot à partir d’un préréglage.

**État.** Un préréglage est une copie de réglages appliquée à la création d’un slot, sans lien durable ; il mémorise tout sauf le nom et le lieu. `SlotSettingsSnapshot` et `SlotSettingsKeys.apply` fournissent déjà le mécanisme de copie, et « New » (dans la sheet de gestion des slots) propose aujourd’hui les quatre types d’heure. Il existe un fichier `Clock/Preset+Title.swift` : vérifier à quoi se rapporte le type `Preset` dans le code avant de partir de cette base.

**À décider d’abord.** Les préréglages livrés avec l’app, les préréglages de l’utilisateur (enregistrer le réglage d’un slot), l’endroit de l’interface où on les choisit (le menu « New » de la sheet ?).

**À lire.** `Architecture/slots-and-preferences.md`, `Architecture/conventions.md` (« Gérer les slots dans l’interface ») ; `HorlogeSolaire/Panels/SlotsSheet.swift`.

## 4. Lieu par slot

**Objectif.** Permettre à un slot d’avoir son propre lieu (par exemple un cadran pour une autre ville).

**État.** `ClockSlot.place` (`PlaceRecord?`, nil = suit la Home location) est dans le modèle, mais l’écran ne l’utilise pas. La zone de saisie des lieux (`PlaceEntryZone`) est réutilisable : elle sert déjà à Explore > Place et à Settings > Home location (`Architecture/places.md`).

**À décider d’abord.** Le rapport entre le lieu du slot, la Home location et l’exploration ; l’interface pour choisir le lieu d’un slot (la sheet de gestion, ou l’éditeur de nom, avec la zone de saisie) ; l’effet sur le calcul de chaque seconde (le lieu est déjà passé à `activePlace.input(...)`) et sur la mémoire ; le nom du lieu rappelé dans l’éditeur de nom du slot (« Use as name »).

**À lire.** `Architecture/places.md`, `Architecture/slots-and-preferences.md`, `Architecture/clock-screen.md`.

## 5. Nettoyage du code

Points relevés à la lecture du code, sans conséquence fonctionnelle.

- `DialView.swift` : surcharges sans thème apparemment inutilisées (`drawFace(_:)`, `drawSymbol(_:isDay:)`).
- En-têtes de fichier erronés ou dupliqués : `SkyTransition.swift` (dit `SkyTransitions.swift`), `LegacySkyValues.swift` (dit `LegacySkySettings.swift`), `RingVisibility.swift` (dit `SkyRingConfig.swift`, et contient `RingVisibility`, `RingTransitionDuration` et `SkyRingConfig`), `PlaceMemory.swift` (en-tête répété deux fois) ; à vérifier : `LegacyDial.swift`, `SwitchingZeroTests.swift`.
- Organisation de SolarCore : ranger `SkyRingConfig`, `TwilightLimit`, `SkyTransition` et `SkyRingCalculator+Config` (à la racine de `Sources/SolarCore`) dans `Model` ou `Calculation`.
- Commentaires périmés : `ClockInput.init(…dial:layout:)` (« le cadran d’origine ») ; le `switch` de `TimeType.settingsGroup` (deux branches identiques) ; `PrefDefault` (« futurs réglages »).
- `TimeType.swift` contient trois extensions de nature différente (entrée du calcul, zéro, aiguilles) : à répartir.
- Anciens lecteurs « par type d’heure » (`DialLook.stored(for: TimeType)`, `DialLook.key(_:for: TimeType)`, `DialDisplay.stored(for: TimeType)`, `DialDisplay.key(for: TimeType)` et `TimeType.settingsGroup`) : à retirer le jour où l’on abandonne la reprise des réglages de la version 1.
- `ContentView` observe le magasin et recrée `ClockScreen(initialSlot:)` à chaque balayage : une copie non observée du dernier slot affiché l’éviterait.
- Catalogue de chaînes : retirer les anciennes clés devenues obsolètes (« …too far to be used », « Filled from… », « …Nearest listed city… ») une fois les nouvelles vérifiées.
- `PlaceEntryZone.swift` est long (résultats, offre de ville, actions) : envisager de sortir la logique de l’offre et des résultats dans un type testable.

## 6. Tests et intégration continue

- À couvrir : `DialDateText` (ajouter un paramètre `calendar`), puis l’interface (écran et panneaux : aucun test automatique aujourd’hui ; la zone de saisie des lieux se vérifie à la main).
- Intégration continue : aucune. Un essai sur le runner `xcode-27` (branche `v2`, 24 décembre 2026) n’a jamais démarré (le job est resté en file d’attente). Le seul workflow est `mk-docs-pages.yml`. À reprendre si le dépôt reçoit des contributions externes.

## 7. Performance

Chaque seconde, `ClockScreen` recalcule état, anneau, bande et détails ; chaque changement de `UserDefaults` relit les réglages du slot affiché (`reloadOptions()`). Le coût mesuré reste à établir (Instruments), dans son propre chantier, avant toute optimisation.

## 8. Évolutions notées

- Page de préférences de design pour `TickMetrics` ; valeur définitive de `fiveMinuteWidth` ; réglage des hauteurs de `panelsNeededHeight` (celle de l’onglet Settings, 900, est une estimation).
- Une courte légende sous « Zero position » quand « Switching » est choisi, puisque l’étiquette seule n’explique pas son effet.
- Éditeur de nom des slots (`SlotsSheet`) : vérifier la fermeture du clavier sur iPhone, comme dans la zone de saisie des lieux.
- La section Home location est repliée par défaut, même quand le domicile est encore Greenwich : l’ouvrir d’office dans ce cas demanderait un état de plus.

## 9. Publication

- Retirer `ScreenshotClock` ou le garder derrière un drapeau de compilation.
- Mettre à jour `docs/` (guide de l’utilisateur) et `README.md` quand une fonction visible apparaît : la gestion des slots, la ligne « Time type », la section Home location, la ville la plus proche.
- Préparation des captures : `Scripts/screenshot-prep.sh`.
"""


def main():
    for needed in ("ARCHITECTURE.md", "CHANTIERS.md", "Architecture/design-decisions.md"):
        if not os.path.exists(needed):
            sys.exit(needed + " introuvable : lancer ce script depuis la racine du dépôt.")
    with open("CHANTIERS.md", encoding="utf-8") as handle:
        old_chantiers = handle.read()
    if not old_chantiers.startswith("# Chantiers"):
        sys.exit("CHANTIERS.md n’a pas le début attendu. Rien n’a été écrit.")
    with open("ARCHITECTURE.md", encoding="utf-8") as handle:
        architecture = handle.read()
    with open("Architecture/design-decisions.md", encoding="utf-8") as handle:
        decisions = handle.read()

    errors = []
    marker = "\n## Points à nettoyer\n"
    if architecture.count(marker) != 1 or "## Documents" not in architecture:
        errors.append("ARCHITECTURE.md : section « Points à nettoyer » ou « Documents » introuvable")
    else:
        architecture = architecture[:architecture.index(marker)].rstrip("\n") + "\n"
    anchor = "pour rester lisible et de taille raisonnable."
    if architecture.count(anchor) != 1:
        errors.append("ARCHITECTURE.md : phrase « " + anchor + " » introuvable")
    else:
        architecture = architecture.replace(
            anchor, anchor + "\n\nCe qui reste à faire est décrit dans [CHANTIERS.md](CHANTIERS.md).")
    old_ref = "(voir le [Points à nettoyer](../ARCHITECTURE.md))"
    if decisions.count(old_ref) != 1:
        errors.append("Architecture/design-decisions.md : renvoi « Points à nettoyer » introuvable")
    else:
        decisions = decisions.replace(
            old_ref, "(voir la fiche « Vocabulaire » de [CHANTIERS.md](../CHANTIERS.md))")
    if errors:
        print("Ancres introuvables :")
        for line in errors:
            print("  -", line)
        sys.exit("Rien n’a été écrit.")

    with open("ARCHITECTURE.md", "w", encoding="utf-8") as handle:
        handle.write(architecture)
    with open("Architecture/design-decisions.md", "w", encoding="utf-8") as handle:
        handle.write(decisions)
    with open("CHANTIERS.md", "w", encoding="utf-8") as handle:
        handle.write(CHANTIERS_MD)
    print("CHANTIERS.md réécrit :", len(old_chantiers), "->", len(CHANTIERS_MD), "caractères")
    print("ARCHITECTURE.md : sections provisoires retirées")


if __name__ == "__main__":
    main()
