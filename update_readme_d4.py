#!/usr/bin/env python3
"""D4 : met à jour README.md (fonctions de la version 2) et précise la fiche « Publication » de CHANTIERS.md.
À lancer à la racine du dépôt. Tout ou rien : si une ancre manque, rien n’est écrit."""
import os
import sys

EDITS = {
    "README.md": [
        ("- **Four dials**, switched with the arrow buttons or a horizontal swipe: true solar time, mean solar time, Latin hours and legal time. Each can be read on a **12-hour or a 24-hour** layout.",
         "- **Slots**: a list of dials you move through with the arrow buttons or a horizontal swipe. Each slot shows one of four time types (true solar time, mean solar time, Latin hours or legal time) and can be read on a **12-hour or a 24-hour** layout. You can add, duplicate, rename, reorder, deactivate and delete slots (up to 20), and change the time type of a slot.", 1),
        (", set separately for each dial**",
         ", set separately for each slot**", 3),
        ("- **Settings panel** with four tabs: Look, Place, Time and Display.",
         "- **Settings panel** with four tabs: Look (the displayed slot: time type, dial, day and night, sky ring and additional information), Explore (place and time), Slots (the list and its management) and Settings (Home location, black background, keep screen on).", 1),
        ("- **Place**: any city from a bundled list, remembered places, and an exploration mode to look at another location without changing your own.",
         "- **Places**: a Home location that you set once (from the device location, a city of the bundled list, or any coordinates), five remembered places, and an exploration mode to look at another location without changing your own. When you enter coordinates, the app tells you how far the nearest listed city is, and lets you reuse its name or its time zone.", 1),
        ("| `HorlogeSolaire/` | The app: `Clock` (screens and panels), `Dial` (drawing), `Settings` (preferences), `Theme` |",
         "| `HorlogeSolaire/` | The app: `Clock` (main screen), `Panels` (side panels), `Place` (places), `Dial` (drawing), `Settings` (preferences and slots), `Theme` |", 1),
        ("preference migration, dial layout and dial snapshots",
         "preference migrations, slots, dial layout and dial snapshots", 1),
        ("| `Tools/make_cities.py` | Converts the GeoNames `cities15000.txt` file into the compact JSON used by the app |",
         "| `Tools/make_cities.py` | Converts the GeoNames `cities15000.txt` file into the compact JSON used by the app |\n| `ARCHITECTURE.md`, `Architecture/` | How the code is built and why (in French) |\n| `CHANTIERS.md` | The work still to do (in French) |\n| `docs/` | The user guide (MkDocs, published from `main`; it describes the released version 1 until version 2 is merged) |", 1),
    ],
    "CHANTIERS.md": [
        ("- Mettre à jour `docs/` (guide de l’utilisateur) et `README.md` quand une fonction visible apparaît : la gestion des slots, la ligne « Time type », la section Home location, la ville la plus proche.",
         "- `README.md` décrit la version 2 (mis à jour le 28 décembre 2026).\n- `docs/` (guide de l’utilisateur, publié depuis `main` seulement, donc sans effet tant que `v2` n’y est pas fusionnée) décrit encore la version 1 : onglets Look, Place, Time et Display, « Main location », « dial », captures de l’ancienne interface. À réécrire une fois le vocabulaire (fiche 1) fixé, avec de nouvelles captures (`Scripts/screenshot-prep.sh`). Pages concernées : `index.md` (« Quick path »), `interface.md` (contrôles, menu « Dial », accessibilité), `dials.md` (à vérifier). Nouveautés à expliquer : les slots et leur gestion, la ligne « Time type », la section Home location, la ville la plus proche.", 1),
    ],
}


def main():
    errors = []
    texts = {}
    for path in EDITS:
        if not os.path.exists(path):
            sys.exit(path + " introuvable : lancer ce script depuis la racine du dépôt.")
        with open(path, encoding="utf-8") as handle:
            texts[path] = handle.read()
    for path, edits in EDITS.items():
        for old, new, expected in edits:
            found = texts.get(path).count(old)
            if found != expected:
                errors.append(path + " : " + str(found) + " occurrence(s) de « " + old[:70] + "… », attendu " + str(expected))
            else:
                texts[path] = texts.get(path).replace(old, new)
    if errors:
        print("Ancres introuvables :")
        for line in errors:
            print("  -", line)
        sys.exit("Rien n’a été écrit.")
    for path, text in texts.items():
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
    print("README.md et CHANTIERS.md mis à jour.")


if __name__ == "__main__":
    main()
