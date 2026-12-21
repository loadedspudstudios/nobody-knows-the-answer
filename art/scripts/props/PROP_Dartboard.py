"""B23 A chunky, oversized dartboard for the Break Room wall. Read from 2.4 m while aiming. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Dartboard",
    "brief": "A chunky, oversized dartboard for the Break Room wall. Read from 2.4 m while aiming.",
    "category": "prop",
    "dims_m": (1.0, 0.06, 1.0),
    "tris": (200, 900),
    "swatches": ['black', 'cream', 'red', 'plant'],
    "silhouette": "big round board, 20 clear wedges, red and green rings",
    "parts": {
        "primary": "round body, wedges, triple and double rings, bull",
        "secondary": "wire-free rings read by colour alone; the numbers are added in the game",
    },
    "materials": "black and cream wedges, red and green rings",
    "collision": "none",
}

# Radii in metres, shared with src/break/darts.gd (BULL, OUTER_BULL, TRIPLE_IN, TRIPLE_OUT, DOUBLE_IN, DOUBLE_OUT).
RADII = [0.0, 0.028, 0.06, 0.235, 0.28, 0.375, 0.42]


def _ring(name, r0, r1, swatches):
    """20 wedge faces between two radii, colours alternating, wedge 0 centred at the top."""
    import bmesh
    bm = bmesh.new()
    y = 0.045 - 0.052  # 7 mm proud of the body
    pts = []
    for i in range(20):
        a = math.radians(-9 + i * 18)
        pts.append((math.sin(a), math.cos(a)))
    outer = [bm.verts.new((s * r1, y, 0.5 + c * r1)) for s, c in pts]
    inner = [bm.verts.new((s * r0, y, 0.5 + c * r0)) for s, c in pts] if r0 > 0 else [bm.verts.new((0, y, 0.5))] * 20
    for i in range(20):
        j = (i + 1) % 20
        bm.faces.new((inner[i], outer[i], outer[j], inner[j]) if r0 > 0 else (inner[0], outer[i], outer[j]))
    bm.normal_update()
    for f in bm.faces:
        if f.normal.y > 0:
            f.normal_flip()
    o = nk._mesh_object(name, bm)
    nk.set_swatch(o, swatches[0])
    nk.set_swatch(o, swatches[1], range(1, 20, 2))
    return o


def blockout():
    return [nk.lathe("db_body", [(0, 0), (0.5, 0), (0.5, 0.045), (0, 0.045)], loc=(0, 0.045, 0.5), verts=40, swatch="black", rot=(math.pi / 2, 0, 0))]


def detail(parts):
    colours = [("red", "red"), ("plant", "plant"), ("black", "cream"), ("red", "plant"), ("black", "cream"), ("red", "plant")]
    for i, c in enumerate(colours):
        parts.append(_ring(f"db_ring{i}", RADII[i], RADII[i + 1], c))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
