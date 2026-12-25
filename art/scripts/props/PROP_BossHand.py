"""P34-02 The Supervisor's hand with his rubber stamp. The only bit of him anybody ever sees. The arm comes in from -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_BossHand",
    "brief": "A big hand in a navy suit sleeve, holding a very big rubber stamp by its wooden handle. It comes down on the Supervisor's desk after an accusation, filling a third of the screen.",
    "category": "prop",
    "dims_m": (0.34, 0.6, 0.38),
    "dims_tol": 0.3,
    "tris": (300, 3000),
    "swatches": ["skin_mid", "navy", "white", "gold", "wood", "darkwood", "charcoal"],
    "silhouette": "a mitten fist on a stamp, with a thick sleeve rising out of the picture",
    "parts": {
        "primary": "stamp block, handle, fist, sleeve",
        "secondary": "rubber sole, brass plate, four fingers, thumb, cuff, cufflink, signet ring, sleeve buttons",
    },
    "materials": "wood stamp with a charcoal sole, skin hand, white cuff, navy sleeve, gold trinkets",
    "collision": "none (only in the verdict scene)",
    "origin": "custom",
}
TILT = math.radians(74)  # how far the arm leans back from upright


def turned(o, rot, at):
    nk.place(o, tuple(o.location))
    o.rotation_euler = rot
    return nk.place(o, at)


def along(d, z0=0.165, y0=-0.02):
    """A point d metres up the arm from the middle of the fist."""
    return (0, y0 - d * math.sin(TILT), z0 + d * math.cos(TILT))


def blockout():
    return [
        nk.rbox("bh_block", (0.34, 0.13, 0.04), (0, 0, 0.018), "wood", 0.014, 2),
        nk.lathe("bh_handle", [(0.045, 0), (0.026, 0.03), (0.022, 0.09), (0.034, 0.15), (0.036, 0.18), (0.02, 0.2), (0, 0.202)], loc=(0, 0, 0.056), verts=14, swatch="darkwood"),
        nk.loft("bh_fist", [(0.1, 0.045, 0.045, 0, -0.012), (0.118, 0.06, 0.058, 0, -0.014), (0.165, 0.066, 0.062, 0, -0.018), (0.205, 0.056, 0.054, 0, -0.022), (0.218, 0.034, 0.034, 0, -0.024)], swatch="skin_mid", verts=16, power=2.6),
        turned(nk.loft("bh_sleeve", [(0, 0.062, 0.058), (0.1, 0.07, 0.066), (0.42, 0.086, 0.08)], swatch="navy", verts=16, power=2.3), (TILT, 0, 0), along(0.125)),
    ]


def detail(parts):
    parts += [
        nk.rbox("bh_sole", (0.32, 0.11, 0.02), (0, 0, 0), "charcoal", 0.005, 1),
        nk.box("bh_plate", (0.12, 0.004, 0.018), loc=(0, 0.066, 0.03), swatch="gold"),
        turned(nk.loft("bh_wrist", [(0, 0.043, 0.036), (0.1, 0.045, 0.038)], swatch="skin_mid", verts=14, power=2.2), (TILT, 0, 0), along(0.03)),
        turned(nk.loft("bh_cuff", [(0, 0.056, 0.05), (0.05, 0.058, 0.053)], swatch="white", verts=16, power=2.3), (TILT, 0, 0), along(0.095)),
        nk.sphere("bh_link", 0.012, loc=(0.058, along(0.115)[1], along(0.115)[2]), swatch="gold", segments=8, rings=5),
    ]
    for i, z in enumerate((0.115, 0.142, 0.169, 0.195)):  # fingers wrapped round the front of the handle
        parts.append(nk.sphere(f"bh_finger{i}", 0.0155, loc=(-0.004, 0.034 - 0.003 * abs(i - 1), z), swatch="skin_mid", segments=10, rings=6, scale=(3.2, 1.35, 0.95)))
    parts.append(nk.sphere("bh_thumb", 0.017, loc=(-0.05, 0.022, 0.212), swatch="skin_mid", segments=10, rings=6, scale=(1.9, 1.7, 1.0)))
    parts.append(nk.torus("bh_ring", 0.0175, 0.005, loc=(0.03, 0.034, 0.142), swatch="gold", rot=(0, math.pi / 2, 0), verts=10, sides=5))
    for i in range(3):
        d = 0.16 + i * 0.035
        x, y, z = along(d)
        parts.append(nk.sphere(f"bh_button{i}", 0.0085, loc=(0.069 + 0.001 * i, y, z), swatch="gold", segments=8, rings=5))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
