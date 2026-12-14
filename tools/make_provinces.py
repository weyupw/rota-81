"""Simplifies the 81 province outlines for the in-game map.

python tools/make_provinces.py <turkey.json> <cities.ts>
Source: cihadturhan/tr-geojson, (c) OpenStreetMap contributors, ODbL 1.0.
"""
import json
import re
import sys
from pathlib import Path

STEP = 0.02  # A shared grid keeps neighbouring borders together.
text = Path(sys.argv[2]).read_text(encoding="utf-8")
info = {}
for line in re.search(r"const raw = `(.*?)`", text, re.S)[1].splitlines():
    part = line.split("|")
    info[part[0]] = {"region": part[1], "landmark": part[4]}


def area(r):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(r, r[1:] + r[:1])) / 2


def simplify(ring):
    out = []
    for x, y in ring:
        p = [round(round(x / STEP) * STEP, 2), round(round(y / STEP) * STEP, 2)]
        if p in out[-2:]:
            while out[-1] != p:
                out.pop()  # Remove a one-cell spike.
            continue
        out.append(p)
    if len(out) > 1 and out[0] == out[-1]:
        out.pop()
    return out


result = []
for f in json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))["features"]:
    g = f["geometry"]
    polygons = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    rings = sorted((simplify(p[0]) for p in polygons), key=lambda r: -abs(area(r)))
    rings = [r for i, r in enumerate(rings) if len(r) > 2 and (i == 0 or abs(area(r)) > 0.003)]
    name = f["properties"]["name"]
    result.append({"name": name, **info[name], "rings": rings})
assert len(result) == 81
out = Path(__file__).resolve().parent.parent / "game" / "provinces.json"
out.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(len(result), "provinces", sum(len(r) for p in result for r in p["rings"]), "points", out.stat().st_size, "bytes")
