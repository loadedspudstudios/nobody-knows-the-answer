"""CHAR_Base: scripted low-poly character mockup (P2-01) with rigid-part rig and swappable cosmetics.

Run inside Blender (Blender MCP) after nkta_helpers is importable. Call build().
Produces one armature 'CHAR_Rig' with:
  - CHAR_Base mesh (body). Material slots: palette, MAT_NKTA_Skin, MAT_NKTA_Hair
    (Godot overrides the Skin/Hair slot colors for the 3 skin tones and 3 hair colors).
  - 8 cosmetic meshes (COS_*). Godot toggles visibility. "No hat" = hide both hats.
  - 4 office character outfits (COS_NPC_*, P19-04), hidden on players.
P30: soft, rounded shapes (nk.loft) after docs/img/style_target_v2.png: a wide rounded head, sloping sleeves, mitten hands.
Each body part is still skinned 100% to one bone (no weight painting needed), so every clip works unchanged.
Character faces -Y in Blender (exports facing +Z in glTF/Godot).
"""
import bpy, math
import nkta_helpers as nk

SKIN_SLOT, HAIR_SLOT = "MAT_NKTA_Skin", "MAT_NKTA_Hair"

BONES = {  # name: (head, tail, parent)
    "root":        ((0, 0, 0), (0, 0, 0.2), None),
    "hips":        ((0, 0, 0.55), (0, 0, 0.70), "root"),
    "chest":       ((0, 0, 0.70), (0, 0, 1.10), "hips"),
    "neck":        ((0, 0, 1.10), (0, 0, 1.13), "chest"),
    "head":        ((0, 0, 1.13), (0, 0, 1.53), "neck"),
    "upper_arm.L": ((0.29, 0, 1.08), (0.29, 0, 0.86), "chest"),
    "forearm.L":   ((0.29, 0, 0.86), (0.29, 0, 0.66), "upper_arm.L"),
    "hand.L":      ((0.29, 0, 0.66), (0.29, 0, 0.53), "forearm.L"),
    "thigh.L":     ((0.11, 0, 0.55), (0.11, 0, 0.30), "hips"),
    "shin.L":      ((0.11, 0, 0.30), (0.11, 0, 0.08), "thigh.L"),
    "foot.L":      ((0.11, 0, 0.08), (0.11, -0.15, 0.0), "shin.L"),
}
for n in list(BONES):  # mirror .L -> .R
    if n.endswith(".L"):
        h, t, p = BONES[n]
        BONES[n[:-2] + ".R"] = ((-h[0], h[1], h[2]), (-t[0], t[1], t[2]), p[:-2] + ".R" if p.endswith(".L") else p)


def ensure_palette():
    """No-op with the 16-swatch helper; kept for older helper copies loaded via MCP."""
    extra = {
        "skin_light": (0.98, 0.84, 0.72), "skin_mid": (0.84, 0.62, 0.45), "skin_dark": (0.47, 0.31, 0.21),
        "hair_dark": (0.14, 0.11, 0.10), "hair_brown": (0.45, 0.29, 0.17), "hair_ginger": (0.85, 0.45, 0.20),
        "khaki": (0.78, 0.68, 0.48), "red": (0.85, 0.15, 0.15),
    }
    for k, v in extra.items():
        if k not in nk.PALETTE:
            nk.PALETTE[k] = v
            nk.SWATCHES.append(k)


def slot_material(name, swatch):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = nk.palette_material().copy()
    mat.name = name
    return mat


def _bind(o, bone, swatch="beige", slot=None):
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    if slot:
        o.data.materials.append(slot_material(slot, swatch))
        for p in o.data.polygons:
            p.material_index = 1
    return o


def part(name, size, center, bone, swatch, bevel=0.0, slot=None):
    """A rounded box; center = its true centre (x, y, z)."""
    r = max(bevel, min(size) * 0.32)
    o = nk.rbox(name, size, (center[0], center[1], center[2] - size[2] / 2), swatch, r, 3 if r > 0.03 else 2 if r > 0.008 else 1)
    return _bind(o, bone, swatch, slot)


def soft(name, rings, bone, swatch, slot=None, power=2.6, verts=16):
    """A lofted soft shape (see nk.loft)."""
    return _bind(nk.loft(name, rings, swatch=swatch, power=power, verts=verts), bone, swatch, slot)


def ball(name, r, center, bone, swatch, scale=(1, 1, 1), slot=None):
    seg = (6, 4) if r < 0.024 else (8, 6)
    return _bind(nk.sphere(name, r, center, swatch, *seg, scale=scale), bone, swatch, slot)


def plate(name, outline, y, thickness, bone, swatch):
    """A flat shape on the front of the body: outline = [(x, z), ...]."""
    return _bind(nk.extrude(name, outline, thickness, (0, y, 0), swatch), bone, swatch)


# The body's own shapes. Clothes reuse them with `g` metres of extra room, so nothing pokes through.
def torso(name, swatch, g=0.0, low=0.69):
    return soft(name, [(low, 0.195 + g, 0.126 + g), (0.76, 0.208 + g, 0.136 + g), (0.90, 0.217 + g, 0.142 + g), (1.0, 0.219 + g, 0.142 + g),
                       (1.055, 0.205 + g, 0.134 + g), (1.09, 0.165 + g, 0.115 + g), (1.115 + g * 0.5, 0.10 + g * 0.6, 0.085 + g * 0.6)], "chest", swatch, power=4.0, verts=24)


def upper_arm(name, s, x, swatch, g=0.0):
    c = 0.285 * x
    return soft(name, [(0.835, 0.045 + g, 0.05 + g, 0.29 * x, 0), (0.86, 0.060 + g, 0.064 + g, 0.29 * x, 0), (0.96, 0.066 + g, 0.071 + g, c, 0),
                       (1.03, 0.070 + g, 0.074 + g, 0.262 * x, 0), (1.075 + g * 0.5, 0.062 + g, 0.066 + g, 0.232 * x, 0), (1.10 + g * 0.6, 0.036 + g, 0.044 + g, 0.200 * x, 0)], f"upper_arm.{s}", swatch)


def forearm(name, s, x, swatch, g=0.0, flare=0.0):
    c = 0.29 * x
    return soft(name, [(0.655, 0.050 + g + flare, 0.054 + g + flare, c, 0), (0.70, 0.054 + g + flare, 0.058 + g + flare, c, 0),
                       (0.83, 0.059 + g, 0.063 + g, c, 0), (0.875, 0.045 + g, 0.05 + g, c, 0)], f"forearm.{s}", swatch)


def thigh(name, s, x, swatch, g=0.0):
    c = 0.105 * x
    return soft(name, [(0.27, 0.055 + g, 0.06 + g, c, 0), (0.30, 0.072 + g, 0.078 + g, c, 0), (0.44, 0.080 + g, 0.087 + g, c, 0), (0.57, 0.082 + g, 0.092 + g, c, 0)],
                f"thigh.{s}", swatch, power=3.0)


def shin(name, s, x, swatch, g=0.0):
    c = 0.108 * x
    return soft(name, [(0.065, 0.071 + g, 0.079 + g, c, 0), (0.18, 0.070 + g, 0.077 + g, c, 0), (0.30, 0.073 + g, 0.078 + g, c, 0), (0.33, 0.055 + g, 0.06 + g, c, 0)],
                f"shin.{s}", swatch, power=3.0)


def hips(name, swatch, g=0.0):
    return soft(name, [(0.535, 0.150 + g, 0.105 + g), (0.57, 0.183 + g, 0.120 + g), (0.70, 0.197 + g, 0.128 + g), (0.72, 0.195 + g, 0.127 + g)], "hips", swatch, power=3.6, verts=24)


def cyl(name, r, depth, center, bone, swatch, verts=10, rot=(0, 0, 0)):
    o = nk.cylinder(name, r, depth, (center[0], center[1], center[2] - depth / 2), verts, swatch, rot)
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    return o


def finish(name, pieces, rig):
    o = nk.join(name, pieces)
    nk.soften(o, ground=False)
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    o.parent = rig
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    return o


def build_rig():
    arm = bpy.data.armatures.new("CHAR_Rig")
    rig = bpy.data.objects.new("CHAR_Rig", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = {}
    for n, (h, t, p) in BONES.items():
        b = arm.edit_bones.new(n)
        b.head, b.tail = h, t
        eb[n] = b
    for n, (h, t, p) in BONES.items():
        if p:
            eb[n].parent = eb[p]
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.display_type = "STICK"
    return rig


def body(rig):
    P = []
    R90X = (math.radians(90), 0, 0)
    for s, x in (("L", 1), ("R", -1)):
        P += [
            part(f"shoe.{s}", (0.145, 0.255, 0.09), (0.11 * x, -0.045, 0.045), f"foot.{s}", "black", 0.036),
            shin(f"shin.{s}", s, x, "charcoal"),
            thigh(f"thigh.{s}", s, x, "charcoal"),
            upper_arm(f"uparm.{s}", s, x, "offwhite"),
            forearm(f"forearm.{s}", s, x, "offwhite"),
            soft(f"hand.{s}", [(0.505, 0.030, 0.034, 0.288 * x, -0.005), (0.525, 0.052, 0.052, 0.29 * x, -0.005), (0.59, 0.060, 0.058, 0.292 * x, 0),
                               (0.645, 0.048, 0.050, 0.29 * x, 0), (0.67, 0.040, 0.044, 0.29 * x, 0)], f"hand.{s}", "skin_mid", SKIN_SLOT),
            ball(f"thumb.{s}", 0.026, (0.255 * x, -0.045, 0.60), f"hand.{s}", "skin_mid", (0.9, 0.9, 1.5), SKIN_SLOT),
            ball(f"ear.{s}", 0.045, (0.207 * x, 0.012, 1.315), "head", "skin_mid", (0.45, 0.75, 1.05), SKIN_SLOT),
            ball(f"eyewhite.{s}", 0.042, (0.082 * x, -0.183, 1.345), "head", "offwhite", (0.95, 0.35, 1.2)),
            ball(f"pupil.{s}", 0.024, (0.076 * x, -0.194, 1.342), "head", "black", (0.95, 0.35, 1.2)),
            part(f"brow.{s}", (0.095, 0.02, 0.024), (0.086 * x, -0.195, 1.425), "head", "hair_dark", 0.009),
        ]
    P += [
        hips("hips", "charcoal"),
        soft("belt", [(0.692, 0.200, 0.131), (0.724, 0.202, 0.132)], "hips", "darkwood", power=3.8, verts=24),
        part("buckle", (0.055, 0.014, 0.036), (0, -0.134, 0.708), "hips", "gold", 0.005),
        torso("chest", "offwhite"),
        cyl("neck", 0.075, 0.07, (0, 0, 1.13), "neck", "skin_mid"),
        soft("head", [(1.12, 0.105, 0.105), (1.135, 0.150, 0.145), (1.175, 0.187, 0.174), (1.24, 0.203, 0.187), (1.33, 0.206, 0.190), (1.43, 0.203, 0.188),
                      (1.50, 0.190, 0.176), (1.535, 0.155, 0.145), (1.55, 0.095, 0.09)], "head", "skin_mid", SKIN_SLOT, 3.2, 28),
        ball("nose", 0.034, (0, -0.197, 1.285), "head", "skin_mid", (0.95, 0.85, 1.05), SKIN_SLOT),
        _bind(nk.torus("mouth", 0.075, 0.0055, (0, -0.187, 1.283), "darkwood", R90X, (247, 293), 8, 6), "head"),
        soft("hair_top", [(1.462, 0.213, 0.198, 0, 0.006), (1.52, 0.212, 0.197, 0, 0.006), (1.565, 0.188, 0.172, 0, 0.006), (1.592, 0.130, 0.12, 0, 0.01), (1.60, 0.06, 0.055, 0, 0.01)],
             "head", "hair_brown", HAIR_SLOT, 3.0, 24),
        soft("hair_back", [(1.215, 0.150, 0.045, 0, 0.155), (1.26, 0.195, 0.066, 0, 0.142), (1.38, 0.213, 0.085, 0, 0.122), (1.49, 0.213, 0.09, 0, 0.115)],
             "head", "hair_brown", HAIR_SLOT, 3.0, 20),
        part("hair_fringe", (0.345, 0.055, 0.062), (0.01, -0.172, 1.492), "head", "hair_brown", 0.028, HAIR_SLOT),
    ]
    P += [part(f"sideburn{x}", (0.026, 0.07, 0.14), (0.204 * x, -0.055, 1.42), "head", "hair_brown", 0.01, HAIR_SLOT) for x in (1, -1)]
    return finish("CHAR_Base", P, rig)


def cosmetics(rig):
    out = []
    R90X = (math.radians(90), 0, 0)
    LR = (("L", 1), ("R", -1))
    # Hats ("no hat" = both hidden)
    crown = soft("crown", [(1.525, 0.232, 0.222), (1.60, 0.226, 0.214), (1.69, 0.207, 0.188), (1.745, 0.180, 0.155), (1.768, 0.148, 0.12), (1.764, 0.115, 0.085), (1.738, 0.07, 0.035)],
                 "head", "charcoal", verts=28)
    for v in crown.data.vertices:  # the pinch at the front of a proper fedora
        if v.co.z > 1.66 and v.co.y < -0.05 and abs(v.co.x) > 0.05:
            v.co.x *= 1 - 0.28 * min(1.0, (-v.co.y - 0.05) / 0.1)
    brim = nk.lathe("brim", [(0.20, 1.527), (0.29, 1.520), (0.335, 1.534), (0.352, 1.556), (0.345, 1.562), (0.325, 1.548), (0.285, 1.536), (0.20, 1.545)], verts=32, swatch="charcoal", caps=False)
    for v in brim.data.vertices:  # dips at the front, lifts at the sides
        r = math.hypot(v.co.x, v.co.y)
        v.co.z += max(0.0, r - 0.22) * (0.22 * abs(v.co.x) / r - (0.24 if v.co.y < 0 else 0.0) * abs(v.co.y) / r)
    out.append(finish("COS_Hat_Fedora", [_bind(brim, "head"), crown,
        soft("band", [(1.542, 0.238, 0.228), (1.60, 0.232, 0.220)], "head", "black", verts=28)], rig))
    out.append(finish("COS_Hat_Cap", [
        soft("cap", [(1.49, 0.222, 0.208, 0, 0.006), (1.55, 0.224, 0.21, 0, 0.006), (1.62, 0.196, 0.182, 0, 0.006), (1.665, 0.13, 0.12, 0, 0.006), (1.68, 0.05, 0.045, 0, 0.006)], "head", "blue", verts=24),
        soft("visor", [(1.488, 0.150, 0.14, 0, -0.20), (1.512, 0.146, 0.132, 0, -0.20)], "head", "navy", power=2.8, verts=20),
        ball("button", 0.022, (0, 0.006, 1.682), "head", "offwhite", (1, 1, 0.6)),
    ], rig))

    # Outfits
    def collar(y=-0.15, sw="offwhite"):
        return [plate(f"collar{s}", [(0.004 * x, 1.085), (0.075 * x, 1.12), (0.092 * x, 1.075), (0.055 * x, 1.035)][::x], y, 0.022, "chest", sw) for s, x in LR]

    def necktie(sw, y=-0.153, foot=0.755):
        return [plate("tie", [(0, foot), (0.040, foot + 0.045), (0.021, 1.045), (-0.021, 1.045), (-0.040, foot + 0.045)], y, 0.016, "chest", sw),
                part("knot", (0.056, 0.032, 0.046), (0, y - 0.004, 1.062), "chest", sw, 0.012)]

    tie = necktie("coral") + collar(-0.146)
    tie += [plate(f"stripe{i}", [(-0.030 + i * 0.001, 0.985 - i * 0.062), (0.030 - i * 0.001, 1.005 - i * 0.062), (0.030 - i * 0.001, 0.984 - i * 0.062), (-0.030 + i * 0.001, 0.964 - i * 0.062)],
                  -0.1625, 0.003, "chest", "mustard") for i in range(3)]
    out.append(finish("COS_Outfit_ShirtTie", tie, rig))

    haw = [torso("shirt", "coral", 0.013, 0.655)] + collar(-0.156, "coral")
    haw += [upper_arm(f"sleeve.{s}", s, x, "coral", 0.013) for s, x in LR]
    for i, (fx, fz, sw) in enumerate([(-0.12, 1.0, "mint"), (0.08, 0.93, "mustard"), (-0.04, 0.80, "mint"),
                                      (0.15, 0.78, "mustard"), (0.14, 1.03, "mint"), (-0.15, 0.82, "offwhite")]):
        haw += [ball(f"flower{i}_{k}", 0.021, (fx + 0.024 * math.cos(k * 1.2566), -0.153, fz + 0.024 * math.sin(k * 1.2566)), "chest", sw, (1, 0.3, 1)) for k in range(5)]
        haw.append(ball(f"flower{i}_c", 0.014, (fx, -0.158, fz), "chest", "gold", (1, 0.4, 1)))
    out.append(finish("COS_Outfit_Hawaiian", haw, rig))

    tr = [torso("coat", "khaki", 0.018, 0.70),
          soft("skirt", [(0.455, 0.236, 0.172), (0.60, 0.226, 0.160), (0.74, 0.214, 0.150)], "hips", "khaki", power=3.8, verts=24),
          plate("gap", [(-0.052, 0.452), (0.052, 0.452), (0.056, 0.71), (-0.056, 0.71)], -0.163, 0.026, "hips", "charcoal"),
          part("tbelt", (0.115, 0.016, 0.034), (0, -0.172, 0.715), "hips", "darkwood", 0.004),
          part("tbuckle", (0.046, 0.016, 0.040), (0, -0.177, 0.715), "hips", "gold", 0.005),
          plate("tshirt", [(-0.056, 0.70), (0.056, 0.70), (0.085, 1.075), (0.05, 1.11), (-0.05, 1.11), (-0.085, 1.075)], -0.156, 0.022, "chest", "offwhite")]
    tr += necktie("navy", -0.170, 0.765) + collar(-0.166)
    for s, x in LR:
        tr += [plate(f"lapel.{s}", [(0.058 * x, 0.80), (0.150 * x, 1.0), (0.118 * x, 1.03), (0.140 * x, 1.065), (0.098 * x, 1.115), (0.078 * x, 1.06)][::x], -0.168, 0.018, "chest", "khaki"),
               soft(f"tcollar.{s}", [(1.07, 0.052, 0.10, 0.115 * x, 0.03), (1.125, 0.036, 0.09, 0.105 * x, 0.035)], "chest", "khaki"),
               upper_arm(f"tsleeve.{s}", s, x, "khaki", 0.016), forearm(f"tforearm.{s}", s, x, "khaki", 0.014, 0.012),
               ball(f"tbutton.{s}", 0.011, (0.105 * x, -0.166, 0.83), "chest", "darkwood", (1, 0.5, 1)),
               part(f"tpocket.{s}", (0.085, 0.012, 0.022), (0.150 * x, -0.160, 0.585), "hips", "khaki", 0.004)]
    out.append(finish("COS_Outfit_Trench", tr, rig))
    # Accessories
    gl = []
    for s, x in LR:  # big dark shades
        gl += [plate(f"frame.{s}", [(0.014 * x, 1.385), (0.165 * x, 1.398), (0.176 * x, 1.375), (0.158 * x, 1.292), (0.135 * x, 1.278), (0.050 * x, 1.284), (0.026 * x, 1.31)][::x], -0.212, 0.022, "head", "black"),
               plate(f"lens.{s}", [(0.032 * x, 1.374), (0.155 * x, 1.384), (0.143 * x, 1.300), (0.056 * x, 1.298)][::x], -0.224, 0.004, "head", "charcoal"),
               part(f"arm.{s}", (0.016, 0.22, 0.022), (0.206 * x, -0.105, 1.375), "head", "black", 0.005),
               part(f"hinge.{s}", (0.050, 0.016, 0.022), (0.186 * x, -0.208, 1.375), "head", "black", 0.005)]
    gl.append(part("bridge", (0.05, 0.018, 0.018), (0, -0.215, 1.368), "head", "black", 0.006))
    out.append(finish("COS_Acc_Glasses", gl, rig))
    out.append(finish("COS_Acc_Lanyard", [
        part("strapL", (0.025, 0.012, 0.22), (0.06, -0.146, 1.00), "chest", "blue"),
        part("strapR", (0.025, 0.012, 0.22), (-0.06, -0.146, 1.00), "chest", "blue"),
        part("clip", (0.03, 0.015, 0.03), (0, -0.148, 0.885), "chest", "charcoal"),
        part("badge", (0.10, 0.012, 0.13), (0, -0.150, 0.81), "chest", "offwhite"),
        part("photo", (0.04, 0.014, 0.05), (-0.02, -0.153, 0.82), "chest", "blue"),
    ], rig))
    hs = [_bind(nk.torus("band", 0.238, 0.015, (0, 0, 1.385), "charcoal", R90X, (4, 176), 18, 8), "head")]
    for s, x in LR:
        hs += [cyl(f"cup.{s}", 0.065, 0.045, (0.235 * x, 0, 1.33), "head", "charcoal", 10, (0, math.radians(90), 0))]
    hs += [part("boom", (0.02, 0.17, 0.02), (0.23, -0.11, 1.27), "head", "charcoal"),
           part("mic", (0.045, 0.045, 0.045), (0.2, -0.2, 1.255), "head", "coral")]
    out.append(finish("COS_Acc_Headset", hs, rig))
    return out


def npc_outfits(rig):
    """P19-04 (B24): one full outfit per recurring office character. Godot shows exactly one of these on an NPC and
    hides them all on players (CharacterLook). Every shell is at least 5 mm outside the body, so nothing z-fights."""
    LR = (("L", 1), ("R", -1))
    R90X, R90Y = (math.radians(90), 0, 0), (0, math.radians(90), 0)
    out = []

    def shell(tag, swatch, forearm_on=True, legs=None):
        P = [torso(f"{tag}_chest", swatch, 0.012)]
        for s, x in LR:
            P.append(upper_arm(f"{tag}_sleeve{s}", s, x, swatch, 0.012))
            if forearm_on:
                P.append(forearm(f"{tag}_cuff{s}", s, x, swatch, 0.010))
            if legs:
                P += [thigh(f"{tag}_thigh{s}", s, x, legs, 0.010), shin(f"{tag}_shin{s}", s, x, legs, 0.008)]
        if legs:
            P.append(hips(f"{tag}_hips", legs, 0.011))
        return P

    # Mort, the Janitor: slate-blue coverall, flat cap, big moustache, a ring of keys nobody has ever counted.
    j = shell("ja", "steel", legs="steel")
    j += [part("ja_zip", (0.022, 0.012, 0.36), (0, -0.156, 0.90), "chest", "charcoal"),
          part("ja_patch", (0.12, 0.012, 0.055), (0.115, -0.156, 1.0), "chest", "offwhite"),
          part("ja_name", (0.08, 0.010, 0.014), (0.115, -0.163, 1.0), "chest", "red"),
          soft("ja_belt", [(0.686, 0.213, 0.144), (0.726, 0.213, 0.144)], "hips", "black", power=3.8, verts=24),
          cyl("ja_ring", 0.045, 0.012, (-0.215, -0.03, 0.635), "hips", "gold", 10, R90Y),
          part("ja_key1", (0.014, 0.022, 0.08), (-0.218, -0.045, 0.565), "hips", "gold"),
          part("ja_key2", (0.014, 0.022, 0.07), (-0.218, -0.010, 0.57), "hips", "mustard"),
          part("ja_rag", (0.09, 0.02, 0.15), (0.09, 0.145, 0.60), "hips", "coral"),
          soft("ja_cap", [(1.50, 0.222, 0.208, 0, 0.006), (1.58, 0.228, 0.214, 0, 0.006), (1.62, 0.19, 0.18, 0, 0.006), (1.63, 0.08, 0.08, 0, 0.006)], "head", "navy", verts=24),
          part("ja_visor", (0.28, 0.12, 0.025), (0, -0.235, 1.515), "head", "navy", 0.01)]
    j += [part(f"ja_tache{s}", (0.085, 0.035, 0.045), (0.042 * x, -0.21, 1.245), "head", "offwhite", 0.012) for s, x in LR]
    out.append(finish("COS_NPC_Janitor", j, rig))

    # Dolores, the Receptionist: coral blazer, cream blouse, brooch, scarf and a very high bun.
    r = shell("re", "coral")
    r += [part("re_blouse", (0.13, 0.012, 0.30), (0, -0.155, 0.96), "chest", "cream"),
          soft("re_skirt", [(0.42, 0.226, 0.172), (0.60, 0.216, 0.148), (0.725, 0.210, 0.142)], "hips", "navy", power=3.4, verts=24),
          part("re_scarf", (0.22, 0.24, 0.05), (0, -0.01, 1.125), "neck", "mint", 0.015),
          part("re_knot", (0.06, 0.04, 0.09), (0.05, -0.155, 1.075), "chest", "mint", 0.01),
          cyl("re_brooch", 0.026, 0.012, (0.15, -0.158, 1.03), "chest", "gold", 8, R90X),
          ball("re_bunbase", 0.14, (0, 0.04, 1.58), "head", "hair_ginger", (1, 1, 0.55)),
          ball("re_bun", 0.105, (0, 0.05, 1.69), "head", "hair_ginger", (1, 1, 0.85)),
          part("re_pencil", (0.30, 0.018, 0.018), (0, 0.05, 1.655), "head", "mustard")]
    r += [part(f"re_lapel{s}", (0.05, 0.018, 0.26), (0.088 * x, -0.159, 0.98), "chest", "red") for s, x in LR]
    r += [part(f"re_ear{s}", (0.022, 0.022, 0.05), (0.232 * x, 0.0, 1.245), "head", "gold") for s, x in LR]
    out.append(finish("COS_NPC_Receptionist", r, rig))

    # Desmond from IT: green hoodie, tool belt, cable over the shoulder.
    t = shell("it", "plant")
    t += [part("it_pocket", (0.26, 0.014, 0.11), (0, -0.158, 0.80), "chest", "charcoal", 0.005),
          part("it_hood", (0.30, 0.12, 0.13), (0, 0.17, 1.07), "chest", "plant", 0.04),
          soft("it_belt", [(0.670, 0.212, 0.143), (0.722, 0.213, 0.144)], "hips", "wood", power=3.8, verts=24),
          part("it_pouch", (0.045, 0.12, 0.13), (0.222, -0.02, 0.62), "hips", "wood", 0.01),
          part("it_driver", (0.022, 0.022, 0.09), (0.222, -0.04, 0.71), "hips", "red"),
          part("it_tester", (0.05, 0.09, 0.12), (-0.225, -0.02, 0.62), "hips", "mustard", 0.008),
          soft("it_beanie", [(1.49, 0.224, 0.21, 0, 0.006), (1.57, 0.22, 0.206, 0, 0.006), (1.625, 0.17, 0.16, 0, 0.01), (1.65, 0.07, 0.07, 0, 0.014)], "head", "navy", verts=24),
          soft("it_beanband", [(1.475, 0.226, 0.212, 0, 0.006), (1.495, 0.233, 0.219, 0, 0.006), (1.525, 0.226, 0.212, 0, 0.006)], "head", "mustard", verts=24)]
    t += [part(f"it_cord{s}", (0.012, 0.012, 0.13), (0.05 * x, -0.16, 1.02), "chest", "offwhite") for s, x in LR]
    out.append(finish("COS_NPC_IT", t, rig))

    # Pip, the Intern Who Knows Nothing: a shirt two sizes too big, a tie two sizes too short, a lanyard for a giant.
    n = shell("in", "offwhite")
    n += [part("in_tail", (0.45, 0.30, 0.16), (0, 0, 0.665), "hips", "offwhite", 0.02),
          part("in_tie", (0.075, 0.016, 0.13), (0, -0.160, 1.02), "chest", "mint"),
          part("in_strapL", (0.04, 0.014, 0.33), (0.105, -0.161, 0.95), "chest", "mustard"),
          part("in_strapR", (0.04, 0.014, 0.33), (-0.105, -0.161, 0.95), "chest", "mustard"),
          part("in_badge", (0.27, 0.016, 0.20), (0, -0.166, 0.735), "chest", "mustard", 0.006),
          part("in_card", (0.235, 0.012, 0.165), (0, -0.175, 0.735), "chest", "offwhite"),
          part("in_photo", (0.07, 0.010, 0.085), (-0.065, -0.182, 0.745), "chest", "blue"),
          part("in_line1", (0.10, 0.010, 0.022), (0.05, -0.182, 0.77), "chest", "red"),
          part("in_line2", (0.10, 0.010, 0.012), (0.05, -0.182, 0.725), "chest", "charcoal"),
          part("in_tuft", (0.05, 0.05, 0.10), (0.03, 0.02, 1.615), "head", "hair_brown", 0.015),
          part("in_tuft2", (0.04, 0.04, 0.075), (-0.03, 0.05, 1.605), "head", "hair_brown", 0.012)]
    n += [part(f"in_cuffroll{s}", (0.135, 0.145, 0.055), (0.29 * x, 0, 0.695), f"forearm.{s}", "offwhite", 0.012) for s, x in LR]
    out.append(finish("COS_NPC_Intern", n, rig))
    return out


def build():
    ensure_palette()
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    rig = build_rig()
    base = body(rig)
    cos = cosmetics(rig) + npc_outfits(rig)
    return rig, base, cos
