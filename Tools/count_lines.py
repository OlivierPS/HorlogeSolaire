#!/usr/bin/env python3
"""Décompte des lignes du dépôt, par catégorie et par domaine.

Usage (depuis n’importe où) :
    python3 Tools/count_lines.py            # tableau par domaine
    python3 Tools/count_lines.py --top 10   # + les 10 plus gros fichiers de chaque catégorie

Catégories : code source, tests, doc interne, doc publique, outils.
Pour changer le classement, modifier SOURCE_DOMAINS ou classify().
"""
import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", ".build", ".swiftpm", "DerivedData", "build", "site", "node_modules", "xcuserdata", "__pycache__"}
SKIP_DIR_SUFFIXES = (".xcodeproj", ".xcworkspace", ".xcassets", ".docc")

SOURCE = "Code source"
TESTS = "Tests"
INTERNAL = "Doc interne"
PUBLIC = "Doc publique"
TOOLS = "Outils"
CATEGORIES = [SOURCE, TESTS, INTERNAL, PUBLIC, TOOLS]

# Premier préfixe qui correspond ; le dernier est le « reste » de chaque couche.
SOURCE_DOMAINS = [
    ("SolarCore/Sources/SolarCore/Calculation", "SolarCore · Calculs"),
    ("SolarCore/Sources/SolarCore/Model", "SolarCore · Modèles"),
    ("SolarCore/Sources/SolarCore/Time", "SolarCore · Temps, formats, couleurs"),
    ("SolarCore/Sources/SolarCore/Formatting", "SolarCore · Temps, formats, couleurs"),
    ("SolarCore/Sources/SolarCore/Color", "SolarCore · Temps, formats, couleurs"),
    ("SolarCore", "SolarCore · Autres (anneau du ciel…)"),
    ("HorlogeSolaire/Clock", "App · Écran (Clock)"),
    ("HorlogeSolaire/Dial", "App · Dessin (Dial)"),
    ("HorlogeSolaire/Panels", "App · Panneaux (Panels)"),
    ("HorlogeSolaire/Place", "App · Lieux (Place)"),
    ("HorlogeSolaire/Settings", "App · Réglages (Settings)"),
    ("HorlogeSolaire/Theme", "App · Thème (Theme)"),
    ("HorlogeSolaire", "App · Autres"),
]


def classify(rel):
    """Rend (catégorie, domaine) pour un chemin relatif, ou None si le fichier est ignoré."""
    parts = rel.parts
    ext = rel.suffix.lower()
    posix = rel.as_posix()
    if ext == ".swift":
        if any(part.endswith("Tests") or part == "Tests" for part in parts[:-1]):
            return TESTS, ("Tests · SolarCore" if parts[0] == "SolarCore" else "Tests · App")
        for prefix, domain in SOURCE_DOMAINS:
            if posix.startswith(prefix + "/"):
                return SOURCE, domain
        return SOURCE, "Autres (hors dossiers connus)"
    if ext == ".md":
        if parts[0] == "docs":
            return PUBLIC, "Guide de l’utilisateur (docs/)"
        if len(parts) == 1 and rel.name == "README.md":
            return PUBLIC, "README du dépôt"
        if parts[0] == "Architecture":
            return INTERNAL, "Architecture/"
        if len(parts) == 1:
            return INTERNAL, "Racine (ARCHITECTURE, CHANTIERS…)"
        return None
    if ext in (".py", ".sh") and parts[0] in ("Tools", "Scripts"):
        return TOOLS, parts[0] + "/"
    return None


def walk(root):
    for path in sorted(root.rglob("*")):
        rel = path.relative_to(root)
        if any(part in SKIP_DIRS or part.endswith(SKIP_DIR_SUFFIXES) for part in rel.parts[:-1]):
            continue
        if path.is_file():
            yield path, rel


def measure_swift(text):
    code = comment = blank = tests = 0
    in_block = False
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            blank += 1
        elif in_block:
            comment += 1
            if "*/" in line:
                in_block = False
        elif line.startswith("//"):
            comment += 1
        elif line.startswith("/*"):
            comment += 1
            in_block = "*/" not in line
        else:
            code += 1
            if line.startswith("@Test"):
                tests += 1
    return code, comment, blank, tests


def measure_text(text):
    blank = sum(1 for line in text.splitlines() if not line.strip())
    total = len(text.splitlines())
    return total - blank, 0, blank, 0


class Tally:
    def __init__(self):
        self.files = self.code = self.comment = self.blank = self.tests = 0

    def add(self, code, comment, blank, tests):
        self.files += 1
        self.code += code
        self.comment += comment
        self.blank += blank
        self.tests += tests

    @property
    def lines(self):
        return self.code + self.comment + self.blank


def row(label, tally, width):
    return "  {:<{w}} {:>7} {:>8} {:>8} {:>8} {:>8}".format(label, tally.files, tally.lines, tally.code, tally.comment, tally.blank, w=width)


def main():
    parser = argparse.ArgumentParser(description="Décompte des lignes du dépôt.")
    parser.add_argument("--top", type=int, default=0, help="afficher les N plus gros fichiers de chaque catégorie")
    args = parser.parse_args()

    domains = {category: {} for category in CATEGORIES}
    files = {category: [] for category in CATEGORIES}
    for path, rel in walk(ROOT):
        target = classify(rel)
        if target is None:
            continue
        category, domain = target
        try:
            text = path.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            print("Illisible, ignoré :", rel, file=sys.stderr)
            continue
        counts = measure_swift(text) if rel.suffix == ".swift" else measure_text(text)
        domains[category].setdefault(domain, Tally()).add(*counts)
        files[category].append((sum(counts[:3]), rel.as_posix()))

    width = max([len(d) for cat in domains.values() for d in cat] + [20]) + 1
    header = "  {:<{w}} {:>7} {:>8} {:>8} {:>8} {:>8}".format("", "Fichiers", "Lignes", "Code", "Comm.", "Vides", w=width)
    print("Décompte des lignes —", ROOT.name)
    print("(Code = lignes de code ; pour la documentation : lignes non vides)\n")
    print(header)
    grand = Tally()
    for category in CATEGORIES:
        if not domains[category]:
            continue
        total = Tally()
        print("\n" + category)
        for domain in sorted(domains[category]):
            tally = domains[category][domain]
            print(row(domain, tally, width))
            for attr in ("files", "code", "comment", "blank", "tests"):
                setattr(total, attr, getattr(total, attr) + getattr(tally, attr))
        print(row("Total " + category.lower(), total, width))
        if total.tests:
            print("  dont {} fonctions @Test".format(total.tests))
        for attr in ("files", "code", "comment", "blank", "tests"):
            setattr(grand, attr, getattr(grand, attr) + getattr(total, attr))
        if args.top:
            for lines, rel in sorted(files[category], reverse=True)[: args.top]:
                print("    {:>6}  {}".format(lines, rel))
    print("\n" + row("Ensemble", grand, width))


if __name__ == "__main__":
    main()
