#!/usr/bin/env python3
"""Convertit cities15000.txt (GeoNames, CC BY 4.0) en JSON compact pour l'app."""
import json
import sys
import unicodedata

ALT_MIN_POPULATION = 200_000   # noms alternatifs seulement pour les grandes villes
MAX_ALTERNATES = 40
MAX_ALTERNATE_LENGTH = 30


def fold(text):
    decomposed = unicodedata.normalize("NFKD", text)
    return "".join(c for c in decomposed if not unicodedata.combining(c)).lower().strip()


def is_latin(text):
    for ch in text:
        if ch in " -'.’":
            continue
        if not ch.isalpha() or "LATIN" not in unicodedata.name(ch, ""):
            return False
    return True


def main(source, destination):
    cities = []
    with open(source, encoding="utf-8") as handle:
        for line in handle:
            fields = line.rstrip("\n").split("\t")
            if len(fields) < 18 or not fields[17]:
                continue
            population = int(fields[14] or 0)
            entry = {
                "i": int(fields[0]),
                "n": fields[1],
                "c": fields[8],
                "la": round(float(fields[4]), 4),
                "lo": round(float(fields[5]), 4),
                "tz": fields[17],
                "p": population,
            }
            if population >= ALT_MIN_POPULATION:
                seen = {fold(fields[1]), fold(fields[2])}
                alternates = []
                for name in fields[3].split(","):
                    name = name.strip()
                    if not name or len(name) > MAX_ALTERNATE_LENGTH or not is_latin(name):
                        continue
                    key = fold(name)
                    if key in seen:
                        continue
                    seen.add(key)
                    alternates.append(name)
                    if len(alternates) >= MAX_ALTERNATES:
                        break
                if alternates:
                    entry["a"] = alternates
            cities.append(entry)
    cities.sort(key=lambda city: -city["p"])
    with open(destination, "w", encoding="utf-8") as handle:
        json.dump(cities, handle, ensure_ascii=False, separators=(",", ":"))
    print(f"{len(cities)} cities written to {destination}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: make_cities.py cities15000.txt cities.json")
    main(sys.argv[1], sys.argv[2])
