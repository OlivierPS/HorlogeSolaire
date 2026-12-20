#!/usr/bin/env python3
"""Contrôle (et corrige) la typographie française de Localizable.xcstrings.

Règles appliquées aux seules traductions françaises (« fr », « fr-CH », etc.) :
  1. Espace insécable fine (U+202F) devant « : », « ; », « ! » et « ? ».
  2. Espace insécable fine (U+202F) à l’intérieur des guillemets « … ».

Usage (depuis la racine du dépôt) :
  python3 Tools/check_fr_typography.py          # contrôle ; code de sortie 1 s’il y a des écarts
  python3 Tools/check_fr_typography.py --fix    # corrige le fichier en place

Le script est idempotent. La correction est chirurgicale : seules les valeurs concernées
sont remplacées dans le texte du fichier, le reste (mise en forme de Xcode comprise)
n’est jamais réécrit.
"""

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

NNBSP = "\u202f"
# Espaces à remplacer : espace ordinaire, insécable (U+00A0), fine (U+2009).
# U+202F est volontairement absent : une fine insécable correcte n’est jamais retouchée.
SPACES = " \u00a0\u2009"
AFTER_SIGN = r"(?:[\s»)\]]|$)"

RULES = [
    ("espace avant : ; ! ?",
     re.compile(rf"[{SPACES}]+(?=[:;!?]{AFTER_SIGN})"), NNBSP),
    ("espace manquant avant : ; ! ?",
     re.compile(rf"(?<=[^\s\d])(?=[:;!?]{AFTER_SIGN})"), NNBSP),
    ("espace après «",
     re.compile(rf"«[{SPACES}]*(?=\S)"), "«" + NNBSP),
    ("espace avant »",
     re.compile(rf"(?<=\S)[{SPACES}]*»"), NNBSP + "»"),
]

DEFAULT_PATH = (Path(__file__).resolve().parent.parent
                / "HorlogeSolaire" / "Resources" / "Localizable.xcstrings")

VISIBLE = {NNBSP: "⟨NNBSP⟩", "\u00a0": "⟨NBSP⟩", "\u2009": "⟨THIN⟩"}


def visible(text):
    return "".join(VISIBLE.get(c, c) for c in text)


def raw(value):
    """Représentation JSON d’une chaîne, telle qu’elle apparaît dans le fichier."""
    return json.dumps(value, ensure_ascii=False)


def french_values(strings):
    """Rend (clé du catalogue, texte) pour chaque valeur française."""
    def walk(node):
        if isinstance(node, dict):
            for name, child in node.items():
                if name == "value" and isinstance(child, str):
                    yield child
                else:
                    yield from walk(child)
        elif isinstance(node, list):
            for child in node:
                yield from walk(child)

    for key, entry in strings.items():
        localizations = entry.get("localizations", {}) if isinstance(entry, dict) else {}
        for lang, content in localizations.items():
            if lang.split("-")[0] == "fr":
                for value in walk(content):
                    yield key, value


def apply_rules(text):
    """Rend (texte corrigé, noms des règles déclenchées)."""
    fired = []
    for name, pattern, replacement in RULES:
        new = pattern.sub(replacement, text)
        if new != text:
            fired.append(name)
            text = new
    return text, fired


def patch(text, changes):
    """Remplace chaque valeur fautive par sa version corrigée, sans toucher au reste.

    `changes` : {texte d’origine: (texte corrigé, nombre d’occurrences françaises)}.
    Lève ValueError si le nombre de remplacements ne correspond pas (par exemple si le
    même texte existe aussi dans une autre langue) : le fichier n’est alors pas modifié.
    """
    for original, (fixed, expected) in changes.items():
        pattern = re.compile(r'("value"\s*:\s*)' + re.escape(raw(original)))
        text, count = pattern.subn(lambda m: m.group(1) + raw(fixed), text)
        if count != expected:
            raise ValueError(f"{count} remplacement(s) au lieu de {expected} pour : {visible(original)}")
    return text


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--path", type=Path, default=DEFAULT_PATH, help="chemin du .xcstrings")
    parser.add_argument("--fix", action="store_true", help="corrige le fichier en place")
    args = parser.parse_args()

    text = args.path.read_text(encoding="utf-8")
    data = json.loads(text)

    occurrences = Counter()
    fixes = {}
    problems = 0
    for key, original in french_values(data.get("strings", {})):
        fixed, fired = apply_rules(original)
        if fixed == original:
            continue
        occurrences[original] += 1
        fixes[original] = fixed
        problems += 1
        print(f"• {key}")
        print(f"    avant : {visible(original)}")
        print(f"    après : {visible(fixed)}   [{' ; '.join(fired)}]")

    if problems == 0:
        print("OK : aucune correction nécessaire.")
        return 0

    if not args.fix:
        print(f"\n{problems} chaîne(s) à corriger. Relancez avec --fix.")
        return 1

    changes = {original: (fixed, occurrences[original]) for original, fixed in fixes.items()}
    try:
        patched = patch(text, changes)
    except ValueError as error:
        print(f"\nAucune écriture. {error}", file=sys.stderr)
        return 2

    json.loads(patched)
    args.path.write_text(patched, encoding="utf-8")
    print(f"\n{problems} chaîne(s) corrigée(s) dans {args.path}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
