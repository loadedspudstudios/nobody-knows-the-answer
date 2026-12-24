"""P33-25 The chemistry lab: a bench against the office wall with bottles, a bubbling flask and a machine. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ChemBench",
    "brief": "A small chemistry lab: a mint lab bench with a black top, a round flask over a burner with a glass coil into a pink one, a shelf of odd bottles, and a humming machine with three red buttons. Against the office wall by the Forensics desk, seen from 0.7 to 6 m.",
    "category": "furniture",
    "dims_m": (1.6, 0.62, 1.52),
    "tris": (900, 5200),
    "swatches": ["mint", "white", "charcoal", "steel", "sky", "plant", "coral", "blue", "mustard", "gold", "wood", "darkwood", "red", "black", "cream", "slate"],
    "silhouette": "a bench with a round flask on a stand, a row of bottles up high and a box with three big buttons",
    "parts": {
        "primary": "cabinet, top, splash board with a shelf, round flask, pointy flask, machine",
        "secondary": "doors and handles, burner with a flame, ring stand, glass coil, five bottles with labels and corks, buttons, screen, lamp, dish, spill, warning sign",
    },
    "materials": "mint cabinet with white doors, charcoal top, sky glass with plant and coral liquid, steel stand, slate machine with a mint screen and red buttons",
    "collision": "box",
}

T = 0.90  # the worktop
Q = math.pi / 2


def rod(name, a, b, r, swatch, verts=6):
    d = [b[i] - a[i] for i in range(3)]
    n = math.sqrt(sum(x * x for x in d))
    c = nk.cylinder(name, r, n, verts=verts, swatch=swatch)
    nk.place(c, tuple(c.location))
    c.rotation_euler = (0, math.acos(d[2] / n), math.atan2(d[1], d[0]))
    return nk.place(c, a)


def blockout():
    return [nk.rbox("cb_cab", (1.52, 0.52, 0.80), (0, 0.03, 0.06), "mint", 0.012, 1),
            nk.rbox("cb_top", (1.6, 0.62, 0.05), (0, 0, T - 0.05), "charcoal", 0.012, 2),
            nk.rbox("cb_back", (1.56, 0.035, 0.52), (0, 0.285, T), "white", 0.01, 1),
            nk.lathe("cb_round", [(0.03, 0), (0.075, 0.018), (0.103, 0.062), (0.106, 0.10), (0.085, 0.15), (0.045, 0.182), (0.03, 0.2), (0.03, 0.27), (0.037, 0.278)], loc=(-0.52, 0.0, T + 0.16), verts=16, swatch="sky"),
            nk.lathe("cb_cone", [(0.095, 0), (0.1, 0.012), (0.034, 0.15), (0.03, 0.2), (0.037, 0.208)], loc=(-0.2, 0.02, T), verts=14, swatch="sky"),
            nk.rbox("cb_mach", (0.44, 0.32, 0.29), (0.5, 0.05, T + 0.012), "slate", 0.022, 2)]


def bottle(i, x, z, liquid, shape):
    y, out = 0.215, []
    if shape == "round":
        out.append(nk.lathe(f"b{i}", [(0.036, 0), (0.05, 0.014), (0.052, 0.07), (0.022, 0.1), (0.02, 0.128)], loc=(x, y, z), verts=10, swatch=liquid))
    elif shape == "tall":
        out.append(nk.lathe(f"b{i}", [(0.036, 0), (0.038, 0.012), (0.038, 0.115), (0.018, 0.136), (0.017, 0.158)], loc=(x, y, z), verts=10, swatch=liquid))
    else:
        out.append(nk.rbox(f"b{i}", (0.092, 0.07, 0.1), (x, y, z), liquid, 0.012, 1))
        out.append(nk.cylinder(f"bn{i}", 0.02, 0.034, loc=(x, y, z + 0.098), verts=8, swatch=liquid))
    top = {"round": 0.128, "tall": 0.158, "square": 0.128}[shape]
    out.append(nk.cylinder(f"bc{i}", 0.023, 0.026, loc=(x, y, z + top - 0.006), verts=8, swatch="wood"))
    front = {"round": 0.051, "tall": 0.039, "square": 0.036}[shape]
    out.append(nk.box(f"bl{i}", (0.05, 0.004, 0.046), loc=(x, y - front - 0.001, z + 0.026), swatch="cream"))
    return out, (x, y - front - 0.0045, z + 0.049)


def detail(parts):
    parts.append(nk.box("cb_plinth", (1.44, 0.44, 0.07), loc=(0, 0.05, 0), swatch="charcoal"))
    for i in range(4):
        x = -0.555 + i * 0.37
        parts.append(nk.rbox(f"cb_door{i}", (0.34, 0.02, 0.52), (x, -0.235, 0.1), "white", 0.008, 1))
        parts.append(nk.rbox(f"cb_draw{i}", (0.34, 0.02, 0.17), (x, -0.235, 0.65), "white", 0.008, 1))
        parts.append(nk.rbox(f"cb_pull{i}", (0.12, 0.022, 0.018), (x, -0.254, 0.73), "gold", 0.006, 1))
        parts.append(nk.rbox(f"cb_knob{i}", (0.02, 0.022, 0.1), (x + (0.13 if i % 2 == 0 else -0.13), -0.254, 0.46), "gold", 0.006, 1))
    # the shelf and its bottles
    parts += [nk.rbox("cb_shelf", (1.5, 0.15, 0.022), (0, 0.205, T + 0.36), "wood", 0.005, 1)]
    for s in (-1, 1):
        parts.append(nk.box(f"cb_brk{s}", (0.02, 0.13, 0.05), loc=(s * 0.66, 0.21, T + 0.312), swatch="darkwood"))
    z = T + 0.382
    marks = []
    for i, (x, liq, sh) in enumerate([(-0.62, "coral", "round"), (-0.44, "blue", "tall"), (-0.26, "mustard", "square"), (-0.07, "plant", "round"), (0.10, "coral", "tall"), (0.27, "blue", "round")]):
        b, m = bottle(i, x, z, liq, sh)
        parts += b
        marks.append(m)
    for i, (x, y, zz) in enumerate(marks):  # odd symbols, no names
        k = i % 3
        if k == 0:
            parts.append(nk.lathe(f"sy{i}", [(0.013, 0), (0.012, 0.004), (0, 0.004)], loc=(x, y + 0.002, zz), verts=10, swatch="black", rot=(Q, 0, 0)))
        elif k == 1:
            for j in (-1, 1):
                parts.append(nk.box(f"sy{i}{j}", (0.026, 0.003, 0.006), loc=(x, y, zz + j * 0.008), swatch="black"))
        else:
            parts.append(nk.box(f"sy{i}", (0.02, 0.003, 0.02), loc=(x, y, zz - 0.01), swatch="black"))
    # burner, flame, stand and the green stuff in the round flask
    fx = -0.52
    parts += [nk.lathe("bu_foot", [(0.05, 0), (0.046, 0.014), (0.014, 0.02), (0.013, 0.09), (0.018, 0.094), (0, 0.094)], loc=(fx, 0, T), verts=12, swatch="steel"),
              nk.lathe("bu_flame", [(0.012, 0), (0.021, 0.022), (0.011, 0.05), (0.003, 0.068), (0, 0.068)], loc=(fx, 0, T + 0.093), verts=8, swatch="mustard"),
              nk.lathe("fl_green", [(0.072, 0), (0.101, 0.042), (0.1085, 0.081), (0.106, 0.1), (0, 0.1)], loc=(fx, 0, T + 0.18), verts=16, swatch="plant"),
              nk.lathe("fl_pink", [(0.0975, 0), (0.1, 0.012), (0.068, 0.082), (0, 0.082)], loc=(-0.2, 0.02, T + 0.002), verts=14, swatch="coral"),
              nk.rbox("st_foot", (0.2, 0.13, 0.016), (fx - 0.09, 0.03, T), "steel", 0.005, 1),
              nk.cylinder("st_rod", 0.008, 0.5, loc=(fx - 0.155, 0.03, T + 0.01), verts=8, swatch="steel"),
              nk.torus("st_ring", 0.075, 0.007, loc=(fx, 0, T + 0.172), swatch="steel", verts=16, sides=6),
              rod("st_arm", (fx - 0.155, 0.03, T + 0.172), (fx - 0.072, 0.006, T + 0.172), 0.007, "steel"),
              rod("st_arm2", (fx - 0.155, 0.03, T + 0.40), (fx - 0.03, 0.0, T + 0.40), 0.007, "steel"),
              nk.cylinder("fl_stop", 0.033, 0.03, loc=(fx, 0, T + 0.428), verts=10, swatch="wood"),
              nk.cylinder("fl_stop2", 0.033, 0.026, loc=(-0.2, 0.02, T + 0.198), verts=10, swatch="wood")]
    # the coil: out of one flask, round and round, into the other
    path = [(fx, 0, T + 0.455), (fx, 0, T + 0.50), (fx + 0.04, 0, T + 0.515), (fx + 0.09, 0, T + 0.50)]
    for k in range(13):
        a = k / 12 * math.tau * 2.0
        path.append((fx + 0.09 + k * 0.018, -0.034 * math.sin(a), T + 0.468 - k * 0.0127 + 0.030 * math.cos(a)))
    path += [(-0.2, 0.01, T + 0.30), (-0.2, 0.02, T + 0.226)]
    for i, (a, b) in enumerate(zip(path, path[1:])):
        parts.append(rod(f"co{i}", a, b, 0.0075, "sky", 4))
    # a puddle nobody owns up to
    parts.append(nk.lathe("cb_spill", [(0.06, 0), (0.054, 0.004), (0, 0.004)], loc=(-0.02, -0.2, T), verts=12, swatch="plant"))
    parts.append(nk.lathe("cb_spill2", [(0.026, 0), (0.022, 0.004), (0, 0.004)], loc=(0.06, -0.235, T), verts=10, swatch="plant"))
    # the machine
    mx, my, mz = 0.5, -0.112, T + 0.012
    parts += [nk.rbox("ma_scr", (0.19, 0.014, 0.11), (mx - 0.09, my - 0.003, mz + 0.155), "black", 0.01, 1),
              nk.rbox("ma_glow", (0.165, 0.008, 0.086), (mx - 0.09, my - 0.009, mz + 0.167), "mint", 0.006, 1),
              nk.rbox("ma_panel", (0.4, 0.012, 0.115), (mx, my - 0.002, mz + 0.025), "charcoal", 0.01, 1),
              nk.lathe("ma_lampb", [(0.03, 0), (0.028, 0.01), (0, 0.01)], loc=(mx + 0.1, my - 0.001, mz + 0.215), verts=12, swatch="charcoal", rot=(Q, 0, 0)),
              nk.lathe("ma_lamp", [(0.022, 0), (0.016, 0.014), (0.004, 0.02), (0, 0.02)], loc=(mx + 0.1, my - 0.01, mz + 0.215), verts=12, swatch="mustard", rot=(Q, 0, 0)),
              nk.box("ma_sign", (0.2, 0.004, 0.03), loc=(mx - 0.085, my - 0.002, mz + 0.115 + 0.015 - 0.0), swatch="cream")]
    for i, w in enumerate((0.06, 0.045, 0.028)):
        parts.append(nk.box(f"ma_line{i}", (w, 0.003, 0.008), loc=(mx - 0.09 - (0.075 - w) / 2, my - 0.0145, mz + 0.226 - i * 0.02), swatch="plant"))
    for i in range(3):
        parts.append(nk.lathe(f"ma_btn{i}", [(0.041, 0), (0.041, 0.012), (0.033, 0.022), (0, 0.024)], loc=(mx - 0.125 + i * 0.125, my - 0.006, mz + 0.082), verts=14, swatch="red", rot=(Q, 0, 0)))
    parts += [nk.lathe("ma_pipe", [(0.024, 0), (0.024, 0.07), (0.032, 0.078), (0.03, 0.09), (0, 0.09)], loc=(mx + 0.13, 0.09, mz + 0.29), verts=10, swatch="steel"),
              nk.lathe("di_dish", [(0.07, 0), (0.078, 0.02), (0.072, 0.02), (0.066, 0.008), (0, 0.008)], loc=(0.17, -0.09, T), verts=16, swatch="sky"),
              nk.lathe("di_goo", [(0.055, 0), (0.044, 0.012), (0.012, 0.016), (0, 0.016)], loc=(0.17, -0.09, T + 0.007), verts=10, swatch="coral")]
    # DO NOT LICK, more or less
    parts += [nk.box("cb_sign", (0.16, 0.006, 0.12), loc=(0.6, 0.262, T + 0.385), swatch="mustard"),
              nk.box("cb_bang", (0.016, 0.004, 0.05), loc=(0.6, 0.2575, T + 0.435), swatch="black"),
              nk.box("cb_dot", (0.016, 0.004, 0.016), loc=(0.6, 0.2575, T + 0.408), swatch="black")]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
