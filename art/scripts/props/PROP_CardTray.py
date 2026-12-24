"""P33-26 The Intel desk's tray of look-alikes, with a magnifying glass. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_CardTray",
    "brief": "A shallow wooden evidence tray with a mess of access cards and tickets in it, and a magnifying glass lying on top of them. Sits at the front of the Intel desk, seen from 0.6 m.",
    "category": "prop",
    "dims_m": (0.32, 0.23, 0.038),
    "dims_tol": 0.25,
    "tris": (200, 2600),
    "swatches": ["wood", "darkwood", "navy", "cream", "white", "coral", "blue", "mustard", "charcoal", "sky", "gold", "red", "skin_light"],
    "silhouette": "a flat tray with bright cards and a round glass with a handle",
    "parts": {
        "primary": "tray floor, four rims, lens ring",
        "secondary": "seven cards with stripes, stamps and little portraits, two tickets, lens, handle, evidence flag",
    },
    "materials": "wood tray with a navy floor, white and cream cards with coat colours, gold lens ring, red handle",
    "collision": "none (desk clutter)",
}
W, D = 0.30, 0.21
HANDLE = 1.02  # which way the handle points


def turned(parts, yaw, at):
    out = []
    for o in parts:
        nk.place(o, tuple(o.location))
        o.rotation_euler = (0, 0, yaw)
        out.append(nk.place(o, at))
    return out


def blockout():
    p = [nk.rbox("ct_floor", (W, D, 0.01), (0, 0, 0), "navy", 0.003, 1)]
    for s in (-1, 1):
        p.append(nk.rbox(f"ct_side{s}", (0.014, D + 0.014, 0.036), (s * W / 2, 0, 0), "wood", 0.005, 1))
        p.append(nk.rbox(f"ct_end{s}", (W + 0.014, 0.014, 0.036), (0, s * D / 2, 0), "wood", 0.005, 1))
    p += turned([nk.torus("ct_ring", 0.042, 0.007, loc=(0, 0, 0), swatch="gold", verts=16, sides=6)], 0, (0.03, -0.02, 0.026))
    return p


def detail(parts):
    cards = [(-0.095, 0.05, 0.12, "white", "coral"), (-0.02, 0.052, -0.08, "cream", "blue"), (0.062, 0.05, 0.2, "white", "mustard"), (-0.098, -0.03, -0.14, "cream", "blue"),
             (-0.03, -0.028, 0.1, "white", "coral"), (0.055, -0.03, -0.1, "white", "blue"), (0.0, 0.012, 0.34, "cream", "coral")]
    for i, (x, y, yaw, paper, band) in enumerate(cards):
        z = 0.0105 + (0.006 if i == 6 else 0.0) + i * 0.0004
        card = [nk.box(f"c{i}", (0.07, 0.048, 0.004), loc=(0, 0, 0), swatch=paper),
                nk.box(f"cb{i}", (0.07, 0.011, 0.0052), loc=(0, 0.0185, 0), swatch=band),
                nk.box(f"cf{i}", (0.017, 0.02, 0.0055), loc=(-0.022, -0.006, 0), swatch="skin_light"),
                nk.box(f"cl{i}", (0.03, 0.004, 0.0055), loc=(0.012, 0.0, 0), swatch="charcoal"),
                nk.box(f"cm{i}", (0.022, 0.004, 0.0055), loc=(0.008, -0.01, 0), swatch="charcoal")]
        parts += turned(card, yaw, (x, y, z))
    parts += turned([nk.lathe("ct_lens", [(0.038, 0), (0.03, 0.005), (0.01, 0.007), (0, 0.007)], loc=(0, 0, 0), verts=16, swatch="sky")], 0, (0.03, -0.02, 0.022))
    h = nk.cylinder("ct_grip", 0.0085, 0.085, loc=(0, 0, -0.0425), verts=8, swatch="red", rot=(math.pi / 2, 0, 0))
    parts += turned([h], HANDLE, (0.03 + 0.087 * math.sin(HANDLE), -0.02 - 0.087 * math.cos(HANDLE), 0.026))
    parts.append(nk.box("ct_tag", (0.07, 0.004, 0.022), loc=(-0.07, -D / 2 - 0.0085, 0.008), swatch="cream"))
    parts.append(nk.box("ct_ink", (0.045, 0.003, 0.005), loc=(-0.07, -D / 2 - 0.0105, 0.017), swatch="charcoal"))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
