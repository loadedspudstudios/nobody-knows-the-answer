"""P33-17 The Intel desk's oscilloscope: a round green screen, too many dials and a note from IT. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_Oscilloscope",
    "brief": "A blue-grey lab oscilloscope from another decade with a big round green screen, six dials, a carrying handle and a yellow note from IT stuck to its top corner. Sits on the Intel desk, seen from 0.6 m.",
    "category": "prop",
    "dims_m": (0.34, 0.33, 0.3),
    "tris": (300, 1200),
    "swatches": ["steel", "cream", "charcoal", "black", "plant", "mint", "white", "gold", "coral", "mustard"],
    "silhouette": "a box with one big round eye and a handle on top",
    "parts": {
        "primary": "case, front plate, round screen hood",
        "secondary": "green glass with a wave on it, six dials with marks, two plugs, a switch light, handle, feet, sticky note, a cable",
    },
    "materials": "steel case, cream front plate, charcoal hood and dials, plant green glass with a mint wave, mustard note",
    "collision": "none (desk clutter)",
}

F = -0.13
C = (-0.062, 0.16)  # the middle of the screen


def blockout():
    return [nk.rbox("os_case", (0.32, 0.26, 0.22), (0, 0.01, 0.022), "steel", 0.016, 2),
            nk.rbox("os_plate", (0.3, 0.014, 0.2), (0, F + 0.006, 0.032), "cream", 0.006, 1),
            nk.lathe("os_hood", [(0.082, 0), (0.082, 0.03), (0.07, 0.034), (0.066, 0.012), (0, 0.012)], loc=(C[0], F + 0.004, C[1]), verts=20, swatch="charcoal", rot=(math.pi / 2, 0, 0))]


def detail(parts):
    q = math.pi / 2
    parts.append(nk.lathe("os_glass", [(0.066, 0), (0.05, 0.006), (0, 0.009)], loc=(C[0], F - 0.007, C[1]), verts=20, swatch="plant", rot=(q, 0, 0)))
    pts = [(-0.05, 0.0), (-0.034, 0.026), (-0.012, -0.028), (0.012, 0.028), (0.034, -0.026), (0.05, 0.0)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        w = nk.box(f"os_wave{i}", (math.dist(a, b) + 0.004, 0.004, 0.007), loc=(0, 0, -0.0035), swatch="mint")
        w.rotation_euler = (0, -math.atan2(b[1] - a[1], b[0] - a[0]), 0)
        parts.append(nk.place(w, (C[0] + (a[0] + b[0]) / 2, F - 0.018, C[1] + (a[1] + b[1]) / 2)))
    for i in range(6):
        x, z = 0.058 + (i % 2) * 0.054, 0.204 - (i // 2) * 0.05
        parts.append(nk.lathe(f"os_dial{i}", [(0.019, 0), (0.017, 0.014), (0, 0.015)], loc=(x, F, z), verts=10, swatch="coral" if i == 1 else "charcoal", rot=(q, 0, 0)))
        parts.append(nk.box(f"os_mark{i}", (0.004, 0.004, 0.016), loc=(x, F - 0.0155, z - 0.002), swatch="white"))
    for i in range(3):
        parts.append(nk.lathe(f"os_plug{i}", [(0.011, 0), (0.011, 0.012), (0.006, 0.012), (0.006, 0.004), (0, 0.004)], loc=(-0.11 + i * 0.042, F, 0.054), verts=10, swatch="gold", rot=(q, 0, 0)))
    parts.append(nk.lathe("os_led", [(0.007, 0), (0, 0.006)], loc=(0.085, F, 0.054), verts=8, swatch="coral", rot=(q, 0, 0)))
    for s in (-1, 1):
        parts.append(nk.box(f"os_arm{s}", (0.014, 0.02, 0.04), loc=(s * 0.1, 0.02, 0.236), swatch="charcoal"))
        for y in (-0.08, 0.1):
            parts.append(nk.lathe(f"os_foot{s}{y}", [(0.018, 0), (0.014, 0.024), (0, 0.024)], loc=(s * 0.12, y, 0), verts=8, swatch="black"))
    parts.append(nk.rbox("os_grip", (0.23, 0.03, 0.02), (0, 0.02, 0.272), "charcoal", 0.008, 1))
    note = nk.box("os_note", (0.062, 0.003, 0.062), loc=(0, 0, -0.031), swatch="mustard")
    note.rotation_euler = (0.12, 0.14, 0)
    parts.append(nk.place(note, (0.125, F - 0.012, 0.232)))
    for i in range(2):
        parts.append(nk.box(f"os_ink{i}", (0.036 - i * 0.012, 0.002, 0.005), loc=(0.124, F - 0.0165, 0.236 - i * 0.014), swatch="charcoal"))
    parts.append(nk.torus("os_cable", 0.05, 0.006, loc=(0.06, 0.145, 0.05), swatch="black", rot=(0, q, 0), arc=(0, 200), verts=8, sides=6))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
