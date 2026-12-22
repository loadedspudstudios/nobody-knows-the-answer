"""P29-05 Case 002 evidence: the empty payroll binder. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_EvBinder",
    "brief": "Open ring binder with nothing in it and a green inky thumb on the rings. Print Compare hero, seen at 0.4 m.",
    "category": "prop",
    "dims_m": (0.62, 0.34, 0.1),
    "tris": (200, 1000),
    "swatches": ['navy', 'steel', 'offwhite', 'plant', 'charcoal', 'red'],
    "silhouette": "a wide open binder lying flat with three big arches",
    "parts": {
        "primary": "two covers, spine, three rings",
        "secondary": "ring plate, spine label, green thumb print, torn paper corner",
    },
    "materials": "navy covers, steel rings, green ink",
    "collision": "none (shown on screens and prints; the owner adds a shape if it is ever placed)",
}


def blockout():
    parts = [nk.rbox("bi_left", (0.28, 0.34, 0.014), loc=(-0.17, 0, 0), swatch="navy", radius=0.005, segments=1),
             nk.rbox("bi_right", (0.28, 0.34, 0.014), loc=(0.17, 0, 0), swatch="navy", radius=0.005, segments=1),
             nk.box("bi_spine", (0.07, 0.336, 0.01), swatch="navy")]
    for i, y in enumerate((-0.11, 0, 0.11)):
        parts.append(nk.extrude(f"bi_ring{i}", _arch(0.052, 0.042), 0.01, loc=(0, y, 0.022), swatch="steel"))
    return parts


def _arch(ro, ri):
    n = 8
    outer = [(ro * math.cos(math.pi * k / n), ro * 1.35 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    inner = [(ri * math.cos(math.pi * k / n), ri * 1.35 * math.sin(math.pi * k / n)) for k in range(n, -1, -1)]
    return outer + inner


def detail(parts):
    parts += [nk.rbox("bi_plate", (0.05, 0.3, 0.014), loc=(0, 0, 0.01), swatch="steel", radius=0.005, segments=1),
              nk.box("bi_label", (0.12, 0.05, 0.003), loc=(-0.17, 0.09, 0.013), swatch="offwhite"),
              nk.box("bi_label2", (0.08, 0.008, 0.002), loc=(-0.17, 0.09, 0.0155), swatch="red"),
              nk.box("bi_pocket", (0.2, 0.1, 0.004), loc=(0.18, -0.1, 0.013), swatch="charcoal"),
              nk.flat("bi_scrap", [(0, 0), (0.07, 0.01), (0.045, 0.035), (0.03, 0.03), (0.01, 0.06)], 0.003, loc=(0.045, 0.07, 0.015), swatch="offwhite"),
              nk.sphere("bi_thumb", 0.014, loc=(0.0, -0.115, 0.093), swatch="plant", segments=8, rings=5, scale=(1.25, 0.75, 0.35))]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
