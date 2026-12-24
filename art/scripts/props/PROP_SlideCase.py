"""P33-24 The microscope's case of glass slides, open on the Forensics desk. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_SlideCase",
    "brief": "A small wooden case standing open, green felt inside, with a row of glass slides on edge and one lying in front. Sits beside the microscope on the Forensics desk, seen from 0.6 m.",
    "category": "prop",
    "dims_m": (0.25, 0.21, 0.16),
    "dims_tol": 0.2,
    "tris": (200, 1100),
    "swatches": ["wood", "darkwood", "plant", "sky", "white", "gold", "coral", "mustard", "blue"],
    "silhouette": "an open box with a leaning lid and glass teeth",
    "parts": {
        "primary": "tray, leaning lid",
        "secondary": "felt, nine slides with paper ends, brass catch and hinges, one slide lying in front, a label in the lid",
    },
    "materials": "wood outside, plant green felt, sky blue glass with white, coral, mustard and blue ends, gold fittings",
    "collision": "none (desk clutter)",
}

W, D, H = 0.24, 0.13, 0.055
TILT = -0.30


def blockout():
    lid = nk.rbox("sc_lid", (W, 0.022, 0.125), (0, 0, 0), "wood", 0.005, 1)
    lid.rotation_euler = (TILT, 0, 0)
    return [nk.rbox("sc_tray", (W, D, H), (0, 0, 0), "wood", 0.006, 1), nk.place(lid, (0, D / 2 + 0.004, H - 0.006))]


def detail(parts):
    parts.append(nk.box("sc_felt", (W - 0.022, D - 0.022, 0.004), loc=(0, 0, H - 0.001), swatch="plant"))
    lin = nk.box("sc_lin", (W - 0.026, 0.004, 0.1), loc=(0, -0.012, 0.012), swatch="plant")
    lab = nk.box("sc_label", (0.11, 0.004, 0.04), loc=(0, -0.0145, 0.044), swatch="white")
    ink = nk.box("sc_ink", (0.075, 0.003, 0.006), loc=(0, -0.0172, 0.062), swatch="darkwood")
    for o in (lin, lab, ink):
        nk.place(o, tuple(o.location))
        o.rotation_euler = (TILT, 0, 0)
        parts.append(nk.place(o, (0, D / 2 + 0.002, H - 0.024)))
    ends = ["white", "coral", "white", "mustard", "white", "blue", "white", "white", "coral"]
    for i, e in enumerate(ends):
        x = -0.092 + i * 0.023
        up = 0.012 if i == 5 else 0.0
        parts.append(nk.box(f"sc_glass{i}", (0.0055, 0.078, 0.03), loc=(x, 0.002, H + 0.001 + up), swatch="sky"))
        parts.append(nk.box(f"sc_end{i}", (0.0068, 0.02, 0.031), loc=(x, -0.034, H + 0.001 + up), swatch=e))
    parts.append(nk.box("sc_catch", (0.026, 0.006, 0.02), loc=(0, -D / 2 - 0.002, 0.026), swatch="gold"))
    for s in (-1, 1):
        parts.append(nk.cylinder(f"sc_hinge{s}", 0.007, 0.034, loc=(s * 0.075, D / 2 + 0.001, H - 0.002), verts=8, swatch="gold", rot=(0, math.pi / 2, 0)))
    a = nk.box("sc_out", (0.076, 0.026, 0.005), loc=(0, 0, 0), swatch="sky")
    b = nk.box("sc_outend", (0.02, 0.0268, 0.0062), loc=(-0.029, 0, 0), swatch="mustard")
    for o in (a, b):
        nk.place(o, tuple(o.location))
        o.rotation_euler = (0, 0, 0.16)
        parts.append(nk.place(o, (0.045, -0.092, 0)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
