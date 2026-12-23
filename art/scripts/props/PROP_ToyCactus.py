"""P28-09 Desk item: the desk cactus. Low maintenance. High security. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyCactus",
    "brief": "A little cactus with two raised arms and a pink flower, in a mustard pot. It looks like it surrenders.",
    "category": "prop",
    "dims_m": (0.125, 0.085, 0.17),
    "tris": (100, 500),
    "swatches": ["plant", "mustard", "wood", "coral", "offwhite"],
    "silhouette": "a cactus with both arms up, in a pot",
    "parts": {
        "primary": "pot, trunk, two arms",
        "secondary": "soil, flower, spines, pot rim",
    },
    "materials": "green cactus, mustard pot, coral flower",
    "collision": "box (DeskToy)",
}

def blockout():
    parts = [
        nk.lathe("tc_pot", [(0, 0), (0.030, 0), (0.038, 0.042), (0.042, 0.043), (0.042, 0.055), (0.034, 0.055), (0.034, 0.048), (0, 0.048)], verts=14, swatch="mustard"),
        nk.lathe("tc_trunk", [(0, 0.045), (0.022, 0.048), (0.026, 0.09), (0.024, 0.135), (0.014, 0.150), (0, 0.154)], verts=12, swatch="plant"),
    ]
    for s, h in ((-1, 0.088), (1, 0.074)):
        parts.append(nk.sphere(f"tc_elbow{s}", 0.013, loc=(s * 0.036, 0, h), swatch="plant", segments=8, rings=6, scale=(1.4, 0.95, 0.9)))
        parts.append(nk.lathe(f"tc_arm{s}", [(0, 0), (0.010, 0.002), (0.0115, 0.02), (0.009, 0.036), (0, 0.042)], loc=(s * 0.050, 0, h - 0.004), verts=10, swatch="plant"))
    return parts


def detail(parts):
    nk.paint(parts[0], "wood", lambda c, n: n.z > 0.9 and c.z < 0.05 and c.z > 0.04 and math.hypot(c.x, c.y) < 0.03)
    for i in range(5):
        a = i * math.tau / 5
        parts.append(nk.sphere(f"tc_petal{i}", 0.009, loc=(0.010 * math.cos(a), 0.010 * math.sin(a), 0.158), swatch="coral", segments=6, rings=4, scale=(1, 1, 0.7)))
    parts.append(nk.sphere("tc_bud", 0.006, loc=(0, 0, 0.164), swatch="mustard", segments=6, rings=4))
    for i in range(9):
        a, h = i * 2.2 + 0.4, 0.066 + (i % 3) * 0.028
        parts.append(nk.box(f"tc_spine{i}", (0.004, 0.004, 0.009), loc=(0.0255 * math.cos(a), 0.0255 * math.sin(a), h), swatch="offwhite"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
