"""P25-01 The exam table in the Forensics Lab. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ExamTable",
    "brief": "Steel exam table with a turntable, a UV lamp on a bent arm, a camera on a post and an in-tray for sealed bags. Against the lab's back wall, used from 1 m, seen from the door at 6 m.",
    "category": "furniture",
    "dims_m": (1.4, 0.72, 1.6),
    "tris": (400, 1600),
    "swatches": ["steel", "slate", "charcoal", "mint", "sky", "blue", "offwhite", "coral", "black"],
    "silhouette": "a table with a round plate in the middle, a lamp leaning over it from the left and a camera looking down from the right",
    "parts": {
        "primary": "top, cabinet base, turntable, lamp arm and head, camera post and camera, in-tray",
        "secondary": "drawer lines and handles, glowing lamp tube, lens, red light, ruler edge, tray lip",
    },
    "materials": "steel top, mint cabinet like the lab bench, charcoal lamp and camera, blue tube, coral light",
    "collision": "box (1.4 x 0.72 x 0.9) added by the room",
}
TOP = 0.9


def blockout():
    return [
        nk.rbox("et_top", (1.4, 0.72, 0.05), loc=(0, 0, TOP - 0.05), swatch="steel", radius=0.012, segments=1),
        nk.box("et_base", (1.3, 0.62, TOP - 0.13), loc=(0, 0.02, 0.08), swatch="mint"),
        nk.box("et_kick", (1.2, 0.54, 0.08), loc=(0, 0.03, 0), swatch="charcoal"),
        nk.lathe("et_plate", [(0, 0), (0.14, 0), (0.14, 0.02), (0.2, 0.03), (0.2, 0.05), (0, 0.05)], loc=(0, -0.05, TOP), verts=20, swatch="slate"),
        nk.cylinder("et_lpost", 0.022, 0.46, loc=(-0.3, 0.24, TOP), verts=8, swatch="charcoal"),
        nk.extrude("et_larm", [(-0.02, 0), (0.02, 0.02), (0.21, 0.13), (0.19, 0.165), (-0.02, 0.045)], 0.035, loc=(-0.3, 0.24, TOP + 0.43), swatch="charcoal"),
        nk.rbox("et_lhead", (0.3, 0.12, 0.07), loc=(-0.06, 0.13, TOP + 0.53), swatch="charcoal", radius=0.02, segments=1),
        nk.cylinder("et_cpost", 0.022, 0.62, loc=(0.36, 0.24, TOP), verts=8, swatch="charcoal"),
        nk.rbox("et_cam", (0.17, 0.12, 0.12), loc=(0.33, 0.13, TOP + 0.56), swatch="black", radius=0.015, segments=1),
        nk.box("et_tray", (0.3, 0.4, 0.02), loc=(-0.5, -0.1, TOP), swatch="offwhite"),
    ]


def detail(parts):
    parts += [
        nk.box("et_tube", (0.25, 0.08, 0.012), loc=(-0.06, 0.13, TOP + 0.52), swatch="blue"),
        nk.lathe("et_lens", [(0, 0), (0.042, 0), (0.042, 0.05), (0, 0.05)], loc=(0.33, 0.045, TOP + 0.58), verts=12, swatch="slate", rot=(0.55, 0, 0)),
        nk.lathe("et_glass", [(0, 0), (0.03, 0), (0.03, 0.006), (0, 0.006)], loc=(0.33, 0.045, TOP + 0.574), verts=12, swatch="sky", rot=(0.55, 0, 0)),
        nk.box("et_flash", (0.07, 0.05, 0.035), loc=(0.33, 0.13, TOP + 0.68), swatch="offwhite"),
        nk.sphere("et_rec", 0.011, loc=(0.39, 0.068, TOP + 0.655), swatch="coral", segments=8, rings=5),
        nk.box("et_ruler", (0.34, 0.045, 0.008), loc=(0.0, -0.31, TOP), swatch="offwhite"),
        nk.lathe("et_mat", [(0.17, 0.0505), (0.16, 0.0545), (0, 0.0545)], loc=(0, -0.05, TOP), verts=20, swatch="charcoal"),
    ]
    for i in range(9):
        parts.append(nk.box(f"et_tick{i}", (0.004, 0.024 if i % 2 == 0 else 0.014, 0.0095), loc=(-0.152 + i * 0.038, -0.302, TOP), swatch="charcoal"))
    for x, w in ((-0.65, 0.012), (-0.35, 0.012)):
        parts.append(nk.box(f"et_lip{x}", (w, 0.4, 0.045), loc=(x, -0.1, TOP), swatch="offwhite"))
    for y in (-0.3, 0.1):
        parts.append(nk.box(f"et_lipy{y}", (0.3, 0.012, 0.045), loc=(-0.5, y, TOP), swatch="offwhite"))
    for i, x in enumerate((-0.43, 0.0, 0.43)):
        parts.append(nk.rbox(f"et_drawer{i}", (0.4, 0.02, 0.2), loc=(x, -0.297, 0.6), swatch="offwhite", radius=0.006, segments=1))
        parts.append(nk.rbox(f"et_pull{i}", (0.13, 0.025, 0.025), loc=(x, -0.315, 0.69), swatch="steel", radius=0.006, segments=1))
        parts.append(nk.rbox(f"et_door{i}", (0.4, 0.02, 0.44), loc=(x, -0.297, 0.13), swatch="offwhite", radius=0.006, segments=1))
        parts.append(nk.rbox(f"et_knob{i}", (0.025, 0.025, 0.1), loc=(x + 0.15, -0.315, 0.42), swatch="steel", radius=0.006, segments=1))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
