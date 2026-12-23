"""P33-17 Field's board of sixteen faces, four by four, some of them already turned down. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_FaceBoard",
    "brief": "A guessing-game board: sixteen little frames in four rising rows, each with a sketched face, a few flipped down. Sits on the Field desk, seen from 0.6 m.",
    "category": "prop",
    "dims_m": (0.4, 0.31, 0.19),
    "tris": (300, 1200),
    "swatches": ["blue", "navy", "coral", "offwhite", "skin_light", "skin_mid", "skin_dark", "hair_dark", "hair_brown", "hair_ginger", "charcoal"],
    "silhouette": "four rows of upright little cards climbing a stepped tray",
    "parts": {
        "primary": "stepped tray, sixteen frames",
        "secondary": "a face with hair on each card, hinges, three cards lying down",
    },
    "materials": "blue tray with a navy base, coral frames, offwhite cards, skin and hair swatches for the faces",
    "collision": "none (desk clutter)",
}

DOWN = (1, 2, 6)  # already ruled out


def step(r):
    return -0.1 + r * 0.068, 0.02 + r * 0.02  # y and height of row r, from the front


def blockout():
    parts = [nk.rbox("fb_base", (0.4, 0.31, 0.024), (0, 0, 0), "navy", 0.008, 1),
             nk.extrude("fb_tray", [(-0.14, 0.02), (0.145, 0.02), (0.145, 0.092), (0.073, 0.092), (0.073, 0.072), (0.005, 0.072), (0.005, 0.052), (-0.063, 0.052), (-0.063, 0.034), (-0.14, 0.034)], 0.38, axis="X", swatch="blue")]
    for i in range(16):
        y, z = step(i // 4)
        parts.append(card(i, "fb_frame", (0.078, 0.01, 0.086), 0.0, "coral", y, z))
    return parts


def card(i, name, size, up, swatch, y, z, out=0.0, x=0.0):
    """Something on card i, leaning back a little, or flat on its face when that one is turned down."""
    o = nk.box(f"{name}{i}{x}{up}", size, loc=(x, -out, up), swatch=swatch)
    nk.place(o, tuple(o.location))  # bake it first, so it turns around the hinge
    o.rotation_euler = (1.45 if i in DOWN else -0.16, 0, 0)
    return nk.place(o, (-0.138 + (i % 4) * 0.092, y + 0.03, z + 0.014))


def detail(parts):
    skin = ["skin_light", "skin_mid", "skin_dark", "skin_light", "skin_mid"]
    hair = ["hair_dark", "hair_ginger", "hair_brown", "charcoal"]
    for i in range(16):
        if i in DOWN:
            continue
        y, z = step(i // 4)
        parts.append(card(i, "fb_paper", (0.064, 0.003, 0.07), 0.008, "offwhite", y, z, 0.006))
        parts.append(card(i, "fb_head", (0.03 + (i % 3) * 0.003, 0.004, 0.034), 0.022, skin[(i * 3) % 5], y, z, 0.009))
        h = hair[(i * 7) % 4]
        parts.append(card(i, "fb_hair", (0.038, 0.005, 0.012), 0.054, h, y, z, 0.0095))
        if i % 3 == 0:  # long hair
            for s in (-1, 1):
                parts.append(card(i, "fb_long", (0.007, 0.005, 0.034), 0.022, h, y, z, 0.0095, s * 0.0205))
        elif i % 3 == 1:  # a beard
            parts.append(card(i, "fb_beard", (0.034, 0.005, 0.011), 0.017, h, y, z, 0.0095))
        parts.append(card(i, "fb_top", (0.05, 0.004, 0.013), 0.0085, ["blue", "navy", "charcoal"][i % 3], y, z, 0.008))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
