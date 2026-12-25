"""P33-17 The office TV on its school cart: a wooden set strapped down, a VCR and a pile of tapes. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_TVCart",
    "brief": "An old wood-grain TV strapped to a tall wheeled school cart, a VCR with a tape sticking out on the shelf below and tapes under that. Stands by the Field desk, seen from 1 to 6 m.",
    "category": "prop",
    "dims_m": (0.64, 0.5, 1.3),
    "tris": (500, 2000),
    "swatches": ["steel", "slate", "wood", "darkwood", "black", "charcoal", "cream", "gold", "coral", "mustard", "blue", "mint", "white", "red"],
    "silhouette": "a boxy TV with rabbit ears on top of a tall open cart",
    "parts": {
        "primary": "cart posts and three shelves, TV cabinet, screen frame",
        "secondary": "tube at the back, two dials, speaker slots, rabbit ears, strap, VCR with slot, buttons and clock, seven tapes, casters",
    },
    "materials": "steel cart, wood TV with a cream face, black screen, charcoal VCR with a mint clock, tapes in black with coloured labels, a red strap",
    "collision": "box (office.gd adds it)",
}

TOP = 0.74
F = -0.2  # y of the TV's face


def tape(name, loc, label, yaw=0.0):
    a = nk.rbox(name, (0.19, 0.104, 0.026), (0, 0, 0), "black", 0.003, 1)
    b = nk.box(name + "l", (0.14, 0.004, 0.017), loc=(0, -0.0535, 0.0045), swatch=label)
    out = []
    for o in (a, b):
        nk.place(o, tuple(o.location))
        o.rotation_euler = (0, 0, yaw)
        out.append(nk.place(o, loc))
    return out


def blockout():
    p = [nk.rbox(f"tv_shelf{i}", (0.62, 0.48, 0.03), (0, 0, z), "slate", 0.008, 1) for i, z in enumerate((0.11, 0.41, TOP - 0.03))]
    for x in (-0.29, 0.29):
        for y in (-0.22, 0.22):
            p.append(nk.box(f"tv_post{x}{y}", (0.026, 0.026, 0.72), loc=(x, y, 0.07), swatch="steel"))
    p.append(nk.rbox("tv_body", (0.56, 0.34, 0.42), (0, F + 0.17, TOP + 0.012), "wood", 0.022, 2))
    p.append(nk.extrude("tv_back", [(0.12, 0.06), (0.21, 0.12), (0.21, 0.29), (0.12, 0.36)], 0.4, loc=(0, 0, TOP), axis="X", swatch="black", bevel=0.012))
    return p


def detail(parts):
    q = math.pi / 2
    parts += [nk.rbox("tv_face", (0.52, 0.02, 0.38), (0, F - 0.004, TOP + 0.032), "cream", 0.012, 1),
              nk.rbox("tv_frame", (0.4, 0.024, 0.33), (-0.045, F - 0.012, TOP + 0.057), "charcoal", 0.03, 2),
              nk.rbox("tv_screen", (0.35, 0.016, 0.28), (-0.045, F - 0.02, TOP + 0.082), "black", 0.034, 2)]
    for i, z in enumerate((0.35, 0.26)):
        parts.append(nk.lathe(f"tv_dial{i}", [(0.032, 0), (0.03, 0.016), (0.022, 0.018), (0, 0.018)], loc=(0.205, F - 0.012, TOP + z), verts=12, swatch="charcoal", rot=(q, 0, 0)))
        parts.append(nk.box(f"tv_tick{i}", (0.007, 0.006, 0.03), loc=(0.205, F - 0.033, TOP + z), swatch="gold"))
    for i in range(4):
        parts.append(nk.box(f"tv_slot{i}", (0.055, 0.006, 0.009), loc=(0.205, F - 0.016, TOP + 0.08 + i * 0.024), swatch="darkwood"))
    parts.append(nk.lathe("tv_foot", [(0.05, 0), (0.042, 0.018), (0, 0.024)], loc=(0, 0, TOP + 0.43), verts=12, swatch="charcoal"))
    for s in (-1, 1):  # rabbit ears
        ear = nk.cylinder(f"tv_ear{s}", 0.005, 0.17, verts=6, swatch="steel", rot=(0, s * 0.7, 0))
        parts.append(nk.place(ear, (s * 0.06, 0, TOP + 0.5)))
        parts.append(nk.sphere(f"tv_tip{s}", 0.011, (s * 0.114, 0, TOP + 0.565), "red", 6, 4))
    # the strap that keeps the school from losing another one
    parts += [nk.box("tv_strap", (0.036, 0.36, 0.006), loc=(-0.2, F + 0.17, TOP + 0.43), swatch="red"),
              nk.box("tv_strapb", (0.036, 0.008, 0.42), loc=(-0.2, F + 0.344, TOP + 0.01), swatch="red")]
    # VCR
    parts += [nk.rbox("vc_body", (0.44, 0.32, 0.1), (-0.03, -0.03, 0.44), "charcoal", 0.008, 1),
              nk.box("vc_slot", (0.21, 0.008, 0.034), loc=(-0.12, -0.192, 0.49), swatch="black"),
              nk.box("vc_clock", (0.085, 0.006, 0.026), loc=(0.09, -0.192, 0.493), swatch="mint")]
    parts += tape("vc_in", (-0.12, -0.19, 0.493), "mustard")
    for i in range(4):
        parts.append(nk.box(f"vc_btn{i}", (0.026, 0.008, 0.012), loc=(0.0 + i * 0.036, -0.193, 0.458), swatch="coral" if i == 0 else "white"))
    for i, (x, lab, yaw) in enumerate([(-0.15, "coral", 0.0), (-0.145, "blue", 0.12), (-0.155, "white", -0.08), (-0.15, "mint", 0.05), (0.1, "white", -0.1), (0.105, "coral", 0.14)]):
        parts += tape(f"tp{i}", (x, -0.09, 0.14 + (i if i < 4 else i - 4) * 0.026), lab, yaw)
    for x in (-0.27, 0.27):
        for y in (-0.2, 0.2):
            parts.append(nk.cylinder(f"tv_wheel{x}{y}", 0.035, 0.024, loc=(x, y, 0.035 - 0.012), verts=10, swatch="black", rot=(0, q, 0)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
