"""A16 / P30 Potted floor plant: terracotta pot and a fountain of pointed leaves (docs/img/style_target_v2.png)."""
import math, nkta_helpers as nk

PLAN = {
    "name": "PROP_PlantFloor",
    "brief": "The big leafy office plant in every corner of the style target. Seen from 1 to 10 m.",
    "category": "furniture",
    "dims_m": (1.0, 1.0, 1.1), "dims_tol": 0.25,
    "tris": (400, 2600),
    "swatches": ["coral", "darkwood", "plant"],
    "silhouette": "a round pot under a wide fountain of drooping pointed leaves",
    "parts": {"primary": "pot, soil, leaf rosette", "secondary": "pot lip, three tiers of leaves"},
    "materials": "terracotta pot, dark soil, bright green leaves",
    "collision": "box (the office adds it)", "origin": "custom",
}


def blockout():
    return [nk.lathe("pf_pot", [(0, 0), (0.15, 0), (0.165, 0.02), (0.215, 0.31), (0.245, 0.315), (0.25, 0.385), (0.235, 0.395), (0.205, 0.39), (0.2, 0.35), (0, 0.35)], verts=20, swatch="coral")]


def detail(parts):
    parts.append(nk.lathe("pf_soil", [(0.2, 0.352), (0.12, 0.372), (0, 0.38)], verts=16, swatch="darkwood", caps=False))
    tiers = [(8, 0.50, 0.17, 0.70, 1.7), (8, 0.62, 0.17, 1.08, 1.5), (6, 0.74, 0.15, 1.36, 0.8)]  # count, length, width, lift, droop
    for t, (n, length, width, lift, droop) in enumerate(tiers):
        for i in range(n):
            a = 2 * math.pi * (i + t * 0.4) / n + math.sin(i * 5.1 + t) * 0.12
            k = 1 + math.sin(i * 7.3 + t * 2) * 0.12
            r = 0.07 - t * 0.02
            parts.append(nk.leaf(f"pf_leaf{t}_{i}", length * k, width, (math.cos(a) * r, math.sin(a) * r, 0.36), a, lift + math.sin(i * 3.7) * 0.08, droop=droop, segs=5))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
