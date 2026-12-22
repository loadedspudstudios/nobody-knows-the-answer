"""CHAR_Base: scripted low-poly character mockup (P2-01) with rigid-part rig and swappable cosmetics.

Run inside Blender (Blender MCP) after nkta_helpers is importable. Call build().
Produces one armature 'CHAR_Rig' with:
  - CHAR_Base mesh (body). Material slots: palette, MAT_NKTA_Skin, MAT_NKTA_Hair
    (Godot overrides the Skin/Hair slot colors for the 3 skin tones and 3 hair colors).
  - Cosmetic meshes (COS_*), listed for the game in src/player/closet.gd. Godot toggles visibility.
    P21-05: everything worn round the neck reaches from 0.142 to 0.178 m in front, so it sits right on every outfit.
  - 4 office character outfits (COS_NPC_*, P19-04), hidden on players.
  - Hairstyles (COS_Hair_*) and the plain black shoes are pieces of their own (P31), so heels and bald heads work.
P31: build(female=True) makes the same list of meshes for the female body. Nothing is modelled twice: finish() bends every
  piece, body and clothes alike, through one shape (female_shape), so whatever fits one body fits the other.
  The bones are the same for both. New pieces live in CHAR_Extras.py (clothes, hair) and CHAR_Hats.py.
P30: soft, rounded shapes (nk.loft) after docs/img/style_target_v2.png: a wide rounded head, sloping sleeves, mitten hands.
Each body part is still skinned 100% to one bone (no weight painting needed), so every clip works unchanged.
Character faces -Y in Blender (exports facing +Z in glTF/Godot).
"""
import bmesh, bpy, math
import nkta_helpers as nk

SKIN_SLOT, HAIR_SLOT, GLOW_SLOT = "MAT_NKTA_Skin", "MAT_NKTA_Hair", "MAT_NKTA_Glow"
FEMALE = False  # set by build()

BONES = {  # name: (head, tail, parent)
    "root":        ((0, 0, 0), (0, 0, 0.2), None),
    "hips":        ((0, 0, 0.55), (0, 0, 0.70), "root"),
    "chest":       ((0, 0, 0.70), (0, 0, 1.10), "hips"),
    "neck":        ((0, 0, 1.10), (0, 0, 1.13), "chest"),
    "head":        ((0, 0, 1.13), (0, 0, 1.53), "neck"),
    "spin":        ((0, 0, 1.55), (0, 0, 1.75), "head"),  # P31: turned by HatFx (disco ball, propeller, siren, saucer)
    "tail":        ((0, 0.17, 1.62), (0, 0.17, 1.80), "head"),  # P31: swung by HatFx (the cat)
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


def ball(name, r, center, bone, swatch, scale=(1, 1, 1), slot=None, rough=None):
    seg = rough or ((6, 4) if r < 0.024 else (8, 6))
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


def _curve(z, points):
    """Smooth interpolation through [(z, value), ...]."""
    if z <= points[0][0]:
        return points[0][1]
    for (z0, a), (z1, b) in zip(points, points[1:]):
        if z <= z1:
            t = (z - z0) / (z1 - z0)
            return a + (b - a) * t * t * (3 - 2 * t)
    return points[-1][1]


def female_shape(co, bone):
    """P31: where a point of the first body, or of anything worn on it, sits on the female body."""
    x, y, z = co
    side = 1 if x >= 0 else -1
    if bone in ("chest", "hips", "neck", "root"):
        x *= _curve(z, [(0.45, 1.04), (0.60, 1.07), (0.70, 0.90), (0.78, 0.80), (0.90, 0.86), (1.02, 0.88), (1.12, 0.80)])
        y *= _curve(z, [(0.50, 1.04), (0.62, 1.06), (0.72, 0.90), (0.80, 0.84), (1.02, 0.88), (1.12, 0.82)])
        if y < 0:  # the chest: one soft shape, the same for skin, shirt and tie, so layers stay in order
            up = math.exp(-((z - 0.945) / (0.062 if z < 0.945 else 0.080)) ** 2)
            y -= 0.040 * up * (1 - 0.30 * math.exp(-(x / 0.030) ** 2)) * max(0.0, 1 - (abs(x) / 0.185) ** 4) * min(1.0, -y / 0.09)
    elif bone.startswith(("upper_arm", "forearm", "hand")):
        k = 0.90 if bone.startswith("hand") else 0.84
        x = side * (0.288 + (abs(x) - 0.288) * k - _curve(z, [(0.60, 0.004), (1.0, 0.030)]))
        y *= k
    elif bone.startswith(("thigh", "shin", "foot")):
        k = _curve(z, [(0.05, 0.86), (0.20, 0.90), (0.30, 0.86), (0.50, 1.02)]) if not bone.startswith("foot") else 0.88
        x = side * (0.108 + (abs(x) - 0.108) * k)
        y *= k
    elif bone == "head":  # a slimmer jaw; from the eyes up both heads are the same, so hats fit
        x *= _curve(z, [(1.13, 0.86), (1.32, 1.0)])
        y *= _curve(z, [(1.13, 0.90), (1.30, 1.0)])
    return x, y, z


def to_female(o):
    o.data.transform(o.matrix_basis)  # the shape is measured from the floor, not from the first piece's own middle
    o.matrix_basis.identity()
    names = {g.index: g.name for g in o.vertex_groups}
    bm = bmesh.new()
    bm.from_mesh(o.data)
    deform = bm.verts.layers.deform.verify()

    def bone(v):
        w = v[deform].items()
        return names[w[0][0]] if len(w) == 1 else "hips"  # only skirts follow more than one bone
    # Flat pieces need points in the middle before they can bend round a curve.
    for axis, cuts in (((0, 0, 1), (0.78, 0.82, 0.86, 0.90, 0.93, 0.96, 0.99, 1.03, 1.07)), ((1, 0, 0), (-0.13, -0.09, -0.05, 0.0, 0.05, 0.09, 0.13))):
        for c in cuts:
            faces = [f for f in bm.faces if all(bone(v) == "chest" for v in f.verts) and f.calc_center_median().y < -0.02]
            geom = faces + list({e for f in faces for e in f.edges}) + list({v for f in faces for v in f.verts})
            bmesh.ops.bisect_plane(bm, geom=geom, dist=0.0015, plane_co=[a * c for a in axis], plane_no=axis)
    for v in bm.verts:
        v.co = female_shape(v.co, bone(v))
    bm.to_mesh(o.data)
    bm.free()


def finish(name, pieces, rig):
    o = nk.join(name, pieces)
    o.data.validate()
    if FEMALE and not name.startswith("COS_Hat_"):
        to_female(o)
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
            part(f"brow.{s}", (0.095, 0.02, 0.016 if FEMALE else 0.024), (0.086 * x, -0.195, 1.430 if FEMALE else 1.425), "head", "hair_dark", 0.009),
        ]
        if FEMALE:
            P += [_bind(nk.extrude(f"lash.{s}{i}", [(0.100 * x, 1.378 - i * 0.012), (0.132 * x, 1.402 - i * 0.022), (0.118 * x, 1.366 - i * 0.012)][::-x], 0.012, (0, -0.196, 0), "black"), "head") for i in range(2)]
    P += [
        hips("hips", "charcoal"),
        soft("belt", [(0.692, 0.200, 0.131), (0.724, 0.202, 0.132)], "hips", "darkwood", power=3.8, verts=24),
        part("buckle", (0.055, 0.014, 0.036), (0, -0.134, 0.708), "hips", "gold", 0.005),
        torso("chest", "offwhite"),
        _bind(nk.cylinder("neck", 0.075, 0.07, (0, 0, 1.095), 10, "skin_mid"), "neck", "skin_mid", SKIN_SLOT),
        soft("head", [(1.12, 0.105, 0.105), (1.135, 0.150, 0.145), (1.175, 0.187, 0.174), (1.24, 0.203, 0.187), (1.33, 0.206, 0.190), (1.43, 0.203, 0.188),
                      (1.50, 0.190, 0.176), (1.535, 0.155, 0.145), (1.55, 0.095, 0.09)], "head", "skin_mid", SKIN_SLOT, 3.2, 28),
        ball("nose", 0.026 if FEMALE else 0.034, (0, -0.193 if FEMALE else -0.197, 1.285), "head", "skin_mid", (0.95, 0.85, 1.05), SKIN_SLOT),
        ball("mouth", 0.030, (0, -0.183, 1.222), "head", "red", (1.15, 0.30, 0.50)) if FEMALE else
        _bind(nk.torus("mouth", 0.075, 0.0055, (0, -0.187, 1.283), "darkwood", R90X, (247, 293), 8, 6), "head"),
    ]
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

    out.append(finish("COS_Outfit_Shirt", collar(-0.146), rig))  # P21-05: the tie is its own item now (COS_Neck_Tie)

    haw = [torso("shirt", "coral", 0.013, 0.655)] + collar(-0.156, "coral")
    haw += [upper_arm(f"sleeve.{s}", s, x, "coral", 0.013) for s, x in LR]
    for i, (fx, fz, sw) in enumerate([(-0.12, 1.0, "mint"), (0.08, 0.93, "mustard"), (-0.04, 0.80, "mint"),
                                      (0.15, 0.78, "mustard"), (0.14, 1.03, "mint"), (-0.15, 0.82, "offwhite")]):
        haw += [ball(f"flower{i}_{k}", 0.021, (fx + 0.024 * math.cos(k * 1.2566), -0.153, fz + 0.024 * math.sin(k * 1.2566)), "chest", sw, (1, 0.3, 1)) for k in range(5)]
        haw.append(ball(f"flower{i}_c", 0.014, (fx, -0.158, fz), "chest", "gold", (1, 0.4, 1)))
    out.append(finish("COS_Outfit_Hawaiian", haw, rig))

    def coat_skirt():
        """P21-05: really open at the front, so whatever trousers you picked show through."""
        o = soft("skirt", [(0.455, 0.236, 0.172), (0.60, 0.226, 0.160), (0.74, 0.214, 0.150)], "hips", "khaki", power=3.8, verts=48)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.normal.z) > 0.9 or (f.calc_center_median().y < 0 and abs(f.calc_center_median().x) < 0.06)], context="FACES")
        bm.to_mesh(o.data)
        bm.free()
        m = o.modifiers.new("Cloth", "SOLIDIFY")
        m.thickness = 0.012
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.modifier_apply(modifier="Cloth")
        return o

    tr = [torso("coat", "khaki", 0.018, 0.70),
          coat_skirt(),
          part("tbelt", (0.115, 0.016, 0.034), (0, -0.172, 0.715), "hips", "darkwood", 0.004),
          part("tbuckle", (0.046, 0.016, 0.040), (0, -0.177, 0.715), "hips", "gold", 0.005),
          plate("tshirt", [(-0.056, 0.70), (0.056, 0.70), (0.085, 1.075), (0.05, 1.11), (-0.05, 1.11), (-0.085, 1.075)], -0.156, 0.022, "chest", "offwhite")]
    tr += collar(-0.166)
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
    hs = [_bind(nk.torus("band", 0.238, 0.015, (0, 0, 1.385), "charcoal", R90X, (4, 176), 18, 8), "head")]
    for s, x in LR:
        hs += [cyl(f"cup.{s}", 0.065, 0.045, (0.235 * x, 0, 1.33), "head", "charcoal", 10, (0, math.radians(90), 0))]
    hs += [part("boom", (0.02, 0.17, 0.02), (0.23, -0.11, 1.27), "head", "charcoal"),
           part("mic", (0.045, 0.045, 0.045), (0.2, -0.2, 1.255), "head", "coral")]
    out.append(finish("COS_Acc_Headset", hs, rig))
    return out


def closet(rig):
    """P21-05 (art list B06): the bigger wardrobe. Shells keep 6 mm or more off the body, like the office characters'."""
    LR = (("L", 1), ("R", -1))
    R90X = (math.radians(90), 0, 0)
    out = []

    def item(name, pieces):
        out.append(finish(name, pieces, rig))

    # --- hats
    cow = soft("cw_crown", [(1.525, 0.236, 0.226), (1.62, 0.224, 0.212), (1.72, 0.198, 0.180), (1.785, 0.172, 0.150), (1.805, 0.130, 0.115), (1.790, 0.07, 0.07)], "head", "wood", verts=28)
    for v in cow.data.vertices:  # the crease along the top
        if v.co.z > 1.74:
            v.co.z -= 0.05 * max(0.0, 1 - abs(v.co.x) / 0.07)
    brim = nk.lathe("cw_brim", [(0.20, 1.527), (0.30, 1.520), (0.375, 1.528), (0.405, 1.545), (0.398, 1.553), (0.365, 1.541), (0.295, 1.536), (0.20, 1.545)], verts=36, swatch="wood", caps=False)
    for v in brim.data.vertices:  # rolled up hard at the sides
        r = math.hypot(v.co.x, v.co.y)
        if r > 0.22:
            v.co.z += (r - 0.22) * (0.95 * (abs(v.co.x) / r) ** 3 - 0.18 * abs(v.co.y) / r)
    item("COS_Hat_Cowboy", [_bind(brim, "head"), cow, soft("cw_band", [(1.545, 0.241, 0.231), (1.59, 0.236, 0.225)], "head", "darkwood", verts=28),
                            part("cw_star", (0.05, 0.016, 0.05), (0, -0.236, 1.572), "head", "gold", 0.006)])
    item("COS_Hat_Beanie", [soft("bn_cap", [(1.49, 0.226, 0.212, 0, 0.006), (1.57, 0.224, 0.210, 0, 0.006), (1.65, 0.180, 0.17, 0, 0.01), (1.69, 0.08, 0.08, 0, 0.014)], "head", "coral", verts=24),
                            soft("bn_band", [(1.455, 0.234, 0.222, 0, 0.002), (1.480, 0.244, 0.232, 0, 0.002), (1.535, 0.242, 0.230, 0, 0.002), (1.55, 0.230, 0.216, 0, 0.004)], "head", "offwhite", power=3.4, verts=28),
                            ball("bn_pom", 0.07, (0, 0.014, 1.735), "head", "offwhite")])
    prop = [soft("pr_cap", [(1.49, 0.222, 0.208, 0, 0.006), (1.55, 0.224, 0.21, 0, 0.006), (1.62, 0.196, 0.182, 0, 0.006), (1.665, 0.13, 0.12, 0, 0.006), (1.68, 0.05, 0.045, 0, 0.006)], "head", "blue", verts=24)]
    for k, sw in ((0, "red"), (2, "mustard"), (4, "plant")):  # beach-ball panels
        nk.paint(prop[0], sw, lambda c, n, k=k: int((math.atan2(c.y - 0.006, c.x) + math.pi) / (math.pi / 3)) % 6 == k)
    prop += [soft("pr_visor", [(1.488, 0.150, 0.14, 0, -0.20), (1.512, 0.146, 0.132, 0, -0.20)], "head", "red", power=2.8, verts=20),
             cyl("pr_pin", 0.010, 0.07, (0, 0.006, 1.705), "head", "steel"), ball("pr_nut", 0.022, (0, 0.006, 1.745), "head", "mustard")]
    prop += [_bind(nk.flat(f"pr_blade{s}", [(0.012 * x, -0.018), (0.15 * x, -0.036), (0.185 * x, 0.0), (0.15 * x, 0.036), (0.012 * x, 0.018)][::x], 0.010, (0, 0.006, 1.727), "mustard" if x > 0 else "red"), "spin") for s, x in LR]
    item("COS_Hat_Propeller", prop)

    # --- tops
    def collar(y=-0.15, sw="offwhite"):
        return [plate(f"c_collar{s}", [(0.004 * x, 1.085), (0.075 * x, 1.12), (0.092 * x, 1.075), (0.055 * x, 1.035)][::x], y, 0.022, "chest", sw) for s, x in LR]

    vest = [torso("sv_vest", "plant", 0.010, 0.70), plate("sv_shirt", [(0, 0.90), (0.075, 1.08), (-0.075, 1.08)], -0.146, 0.020, "chest", "offwhite")] + collar(-0.158)
    vest += [plate(f"sv_dia{i}", [(cx, cz - 0.055), (cx + 0.038, cz), (cx, cz + 0.055), (cx - 0.038, cz)], -0.152, 0.008, "chest", sw)
             for i, (cx, cz, sw) in enumerate(((-0.12, 0.83, "mustard"), (0.0, 0.83, "cream"), (0.12, 0.83, "mustard")))]
    item("COS_Outfit_Vest", vest)

    def blot(name, cx, cz, r, seed):
        pts = [(cx + r * (0.8 + 0.28 * math.sin(k * 2.4 + seed)) * math.cos(k * math.tau / 12), cz + r * (0.85 + 0.25 * math.cos(k * 1.9 + seed)) * math.sin(k * math.tau / 12)) for k in range(12)]
        return plate(name, pts, -0.1425, 0.008, "chest", "darkwood")
    stain = collar(-0.146) + [blot("st_a", 0.115, 0.90, 0.052, 0.3), blot("st_b", 0.150, 0.82, 0.020, 1.7), blot("st_c", 0.085, 0.815, 0.014, 2.9), blot("st_d", -0.13, 0.80, 0.026, 4.0),
                              _bind(nk.torus("st_ring", 0.042, 0.004, (-0.115, -0.144, 0.93), "wood", R90X), "chest")]
    item("COS_Outfit_Stained", stain)

    tux = [torso("tx_coat", "black", 0.014, 0.66), plate("tx_shirt", [(0, 0.80), (0.080, 1.08), (0.05, 1.11), (-0.05, 1.11), (-0.080, 1.08)], -0.150, 0.026, "chest", "white")] + collar(-0.160, "white")
    for s, x in LR:
        tux += [upper_arm(f"tx_sleeve{s}", s, x, "black", 0.012), forearm(f"tx_cuff{s}", s, x, "black", 0.010),
                plate(f"tx_lapel{s}", [(0.012 * x, 0.785), (0.125 * x, 1.0), (0.140 * x, 1.06), (0.098 * x, 1.112), (0.080 * x, 1.06)][::x], -0.160, 0.018, "chest", "charcoal"),
                ball(f"tx_btn{s}", 0.010, (0.035 * x, -0.160, 0.745), "chest", "gold", (1, 0.5, 1))]
    tux.append(part("tx_hanky", (0.05, 0.012, 0.028), (0.155, -0.160, 0.965), "chest", "red", 0.004))
    item("COS_Outfit_Tuxedo", tux)

    # --- face
    def arms(tag, sw):
        return [part(f"{tag}_arm{s}", (0.012, 0.21, 0.016), (0.209 * x, -0.10, 1.372), "head", sw, 0.004) for s, x in LR]
    item("COS_Acc_Round", [_bind(nk.torus(f"rg_rim{s}", 0.062, 0.007, (0.084 * x, -0.216, 1.345), "gold", R90X), "head") for s, x in LR]
         + [part("rg_bridge", (0.05, 0.010, 0.012), (0, -0.218, 1.36), "head", "gold", 0.004)] + [part(f"rg_hinge{s}", (0.068, 0.012, 0.014), (0.178 * x, -0.208, 1.365), "head", "gold", 0.004) for s, x in LR] + arms("rg", "gold"))
    item("COS_Acc_Monocle", [_bind(nk.torus("mo_rim", 0.064, 0.009, (-0.084, -0.218, 1.345), "gold", R90X), "head")]
         + [ball(f"mo_link{i}", 0.0085, (-0.150 - 0.030 * math.sin(i / 7 * math.pi / 2), -0.205 + 0.012 * i, 1.33 - 0.026 * i), "head", "gold") for i in range(8)])
    groucho = [part(f"gr_brow{s}", (0.115, 0.034, 0.042), (0.088 * x, -0.222, 1.442), "head", "black", 0.014) for s, x in LR]
    groucho += [_bind(nk.torus(f"gr_rim{s}", 0.064, 0.012, (0.086 * x, -0.216, 1.345), "black", R90X), "head") for s, x in LR]
    groucho += arms("gr", "black") + [part(f"gr_hinge{s}", (0.066, 0.014, 0.018), (0.180 * x, -0.208, 1.365), "head", "black", 0.004) for s, x in LR]
    groucho += [ball("gr_nose", 0.052, (0, -0.236, 1.292), "head", "coral", (0.95, 0.95, 1.15))]
    groucho += [soft(f"gr_tache{s}", [(1.205, 0.030, 0.020, 0.062 * x, -0.212), (1.225, 0.052, 0.028, 0.052 * x, -0.214), (1.248, 0.034, 0.022, 0.036 * x, -0.214)], "head", "black") for s, x in LR]
    item("COS_Acc_Disguise", groucho)

    # --- round the neck: thick enough to touch a shirt and still lie over a coat
    def tie(tag, sw, foot=0.765):
        return [plate(f"{tag}_tie", [(0, foot), (0.040, foot + 0.045), (0.021, 1.045), (-0.021, 1.045), (-0.040, foot + 0.045)], -0.160, 0.036, "chest", sw),
                part(f"{tag}_knot", (0.056, 0.050, 0.046), (0, -0.160, 1.062), "chest", sw, 0.012)]
    item("COS_Neck_Tie", tie("nt", "coral") + [plate(f"nt_stripe{i}", [(-0.030 + i * 0.001, 0.985 - i * 0.062), (0.030 - i * 0.001, 1.005 - i * 0.062), (0.030 - i * 0.001, 0.984 - i * 0.062),
         (-0.030 + i * 0.001, 0.964 - i * 0.062)], -0.1795, 0.004, "chest", "mustard") for i in range(3)])
    item("COS_Neck_Lanyard", [plate(f"ln_strap{s}", [(0.006 * x, 0.885), (0.026 * x, 0.885), (0.092 * x, 1.09), (0.070 * x, 1.09)][::x], -0.158, 0.034, "chest", "blue") for s, x in LR]
         + [part("ln_clip", (0.03, 0.034, 0.03), (0, -0.161, 0.880), "chest", "charcoal"), part("ln_badge", (0.10, 0.036, 0.13), (0, -0.161, 0.80), "chest", "white", 0.006),
            part("ln_photo", (0.04, 0.008, 0.05), (-0.022, -0.180, 0.812), "chest", "blue", 0.002), part("ln_name", (0.034, 0.008, 0.010), (0.024, -0.180, 0.825), "chest", "charcoal", 0.002),
            part("ln_bar", (0.08, 0.008, 0.012), (0, -0.180, 0.762), "chest", "coral", 0.002)])
    item("COS_Neck_Bow", [plate(f"bw_wing{s}", [(0.010 * x, 1.050), (0.088 * x, 1.018), (0.094 * x, 1.062), (0.088 * x, 1.106), (0.010 * x, 1.074)][::x], -0.164, 0.044, "chest", "red") for s, x in LR]
         + [part("bw_knot", (0.036, 0.058, 0.042), (0, -0.164, 1.062), "chest", "red", 0.012)] + [ball(f"bw_dot{i}", 0.010, (dx, -0.187, dz), "chest", "white", (1, 0.4, 1)) for i, (dx, dz) in enumerate(((0.052, 1.076), (0.070, 1.044), (-0.052, 1.076), (-0.070, 1.044)))])
    fish = [plate("fs_body", [(0, 0.735), (0.040, 0.785), (0.052, 0.850), (0.040, 0.930), (0.014, 0.995), (-0.014, 0.995), (-0.040, 0.930), (-0.052, 0.850), (-0.040, 0.785)], -0.161, 0.036, "chest", "sky"),
            plate("fs_tail", [(0.012, 0.985), (0.046, 1.050), (0, 1.030), (-0.046, 1.050), (-0.012, 0.985)], -0.161, 0.036, "chest", "blue"),
            part("fs_knot", (0.050, 0.048, 0.034), (0, -0.160, 1.068), "chest", "blue", 0.010),
            plate("fs_mouth", [(-0.014, 0.752), (0.014, 0.752), (0.010, 0.760), (-0.010, 0.760)], -0.180, 0.004, "chest", "red")]
    fish += [ball(f"fs_eye{s}", 0.013, (0.022 * x, -0.181, 0.795), "chest", "white", (1, 0.5, 1)) for s, x in LR] + [ball(f"fs_pupil{s}", 0.007, (0.022 * x, -0.187, 0.793), "chest", "black", (1, 0.5, 1)) for s, x in LR]
    fish += [plate(f"fs_scale{i}", [(-0.030, z), (0.030, z), (0.022, z - 0.012), (-0.022, z - 0.012)], -0.1800, 0.004, "chest", "blue") for i, z in enumerate((0.945, 0.910, 0.875, 0.840))]
    item("COS_Neck_Fish", fish)
    item("COS_Neck_Medal", [plate(f"md_ribbon{s}", [(0.004 * x, 0.895), (0.034 * x, 0.895), (0.098 * x, 1.09), (0.062 * x, 1.09)][::x], -0.158, 0.034, "chest", sw) for (s, x), sw in zip(LR, ("red", "blue"))]
         + [cyl("md_disc", 0.056, 0.040, (0, -0.162, 0.855), "chest", "gold", 24, R90X), cyl("md_inner", 0.040, 0.006, (0, -0.184, 0.855), "chest", "mustard", 24, R90X),
            part("md_one", (0.012, 0.006, 0.044), (0, -0.188, 0.855), "chest", "darkwood", 0.002)])

    # --- trousers: hip shells stop just under the belt
    def legs(tag, swatch, g=0.008, flare=0.0):
        P = [soft(f"{tag}_hips", [(0.530, 0.150 + g, 0.105 + g), (0.57, 0.183 + g, 0.120 + g), (0.686, 0.196 + g, 0.128 + g)], "hips", swatch, power=3.6, verts=24)]
        for s, x in LR:
            c = 0.108 * x
            P += [thigh(f"{tag}_thigh{s}", s, x, swatch, g),
                  soft(f"{tag}_shin{s}", [(0.060, 0.071 + g + flare, 0.079 + g + flare, c, 0), (0.18, 0.070 + g + flare * 0.5, 0.077 + g + flare * 0.5, c, 0), (0.30, 0.073 + g, 0.078 + g, c, 0), (0.33, 0.055 + g, 0.06 + g, c, 0)],
                       f"shin.{s}", swatch, power=3.0)]
        return P
    jeans = legs("je", "navy", 0.008, 0.004)
    for s, x in LR:
        jeans += [soft(f"je_turnup{s}", [(0.056, 0.086, 0.094, 0.108 * x, 0), (0.092, 0.086, 0.094, 0.108 * x, 0)], f"shin.{s}", "sky", power=3.0),
                  part(f"je_patch{s}", (0.062, 0.008, 0.060), (0.107 * x, -0.0905, 0.35), f"thigh.{s}", "blue", 0.003)] if x > 0 else [
                  soft(f"je_turnup{s}", [(0.056, 0.086, 0.094, 0.108 * x, 0), (0.092, 0.086, 0.094, 0.108 * x, 0)], f"shin.{s}", "sky", power=3.0)]
    item("COS_Pants_Jeans", jeans)
    khaki = legs("kh", "khaki")
    khaki += [part(f"kh_crease{s}", (0.006, 0.006, 0.20), (0.107 * x, -0.0955, 0.44), f"thigh.{s}", "cream", 0.002) for s, x in LR]
    item("COS_Pants_Khakis", khaki)
    shorts = [soft("sh_hips", [(0.530, 0.158, 0.113), (0.57, 0.191, 0.128), (0.686, 0.204, 0.136)], "hips", "plant", power=3.6, verts=24)]
    for s, x in LR:
        c = 0.107 * x
        shorts += [soft(f"sh_leg{s}", [(0.315, 0.092, 0.100, c, 0), (0.44, 0.091, 0.100, c, 0), (0.57, 0.090, 0.100, c, 0)], f"thigh.{s}", "plant", power=3.0),
                   part(f"sh_pocket{s}", (0.022, 0.09, 0.085), (0.196 * x, 0, 0.41), f"thigh.{s}", "khaki", 0.006),
                   soft(f"sh_skin{s}", [(0.150, 0.077, 0.084, 0.108 * x, 0), (0.24, 0.079, 0.085, 0.108 * x, 0), (0.33, 0.080, 0.086, 0.108 * x, 0), (0.345, 0.060, 0.066, 0.108 * x, 0)], f"shin.{s}", "skin_mid", SKIN_SLOT, 3.0),
                   soft(f"sh_sock{s}", [(0.062, 0.079, 0.087, 0.108 * x, 0), (0.165, 0.081, 0.088, 0.108 * x, 0), (0.182, 0.078, 0.084, 0.108 * x, 0)], f"shin.{s}", "white", power=3.0),
                   soft(f"sh_stripe{s}", [(0.140, 0.083, 0.090, 0.108 * x, 0), (0.156, 0.083, 0.090, 0.108 * x, 0)], f"shin.{s}", "red", power=3.0)]
    item("COS_Pants_Shorts", shorts)
    pj = legs("pj", "mint", 0.012, 0.006)
    for s, x in LR:  # ducks would be better, but at this size they are dots
        pj += [ball(f"pj_dot{s}{i}", 0.015, (cx * x, -0.0995 if z > 0.33 else -0.0945, z), f"{'thigh' if z > 0.33 else 'shin'}.{s}", sw, (1, 0.35, 1))
               for i, (cx, z, sw) in enumerate(((0.080, 0.52, "white"), (0.135, 0.47, "mustard"), (0.080, 0.41, "white"), (0.135, 0.36, "mustard"), (0.085, 0.25, "white"), (0.132, 0.19, "mustard"), (0.085, 0.13, "white")))]
    item("COS_Pants_Pyjamas", pj)
    golf = legs("go", "coral")
    for s, x in LR:
        c = 0.107 * x
        golf += [soft(f"go_bandT{s}{i}", [(z, 0.0905, 0.0975, c, 0), (z + 0.018, 0.0910, 0.0985, c, 0)], f"thigh.{s}", sw, power=3.0) for i, (z, sw) in enumerate(((0.36, "mustard"), (0.43, "navy"), (0.50, "mustard")))]
        golf += [soft(f"go_bandS{s}{i}", [(z, 0.0825, 0.0885, 0.108 * x, 0), (z + 0.018, 0.0825, 0.0885, 0.108 * x, 0)], f"shin.{s}", sw, power=3.0) for i, (z, sw) in enumerate(((0.12, "navy"), (0.20, "mustard"), (0.27, "navy")))]
        golf += [part(f"go_lineT{s}", (0.014, 0.010, 0.22), (c, -0.097, 0.45), f"thigh.{s}", "cream", 0.002), part(f"go_lineS{s}", (0.014, 0.010, 0.22), (0.108 * x, -0.087, 0.19), f"shin.{s}", "cream", 0.002)]
    item("COS_Pants_Golf", golf)

    # --- shoes: shells over the plain black pair
    def shoe(tag, swatch, sole, size=(0.163, 0.275, 0.092), z=0.054):
        P = []
        for s, x in LR:
            P += [part(f"{tag}_up{s}", size, (0.111 * x, -0.046, z), f"foot.{s}", swatch, 0.036),
                  part(f"{tag}_sole{s}", (size[0] + 0.006, size[1] + 0.008, 0.026), (0.111 * x, -0.046, 0.013), f"foot.{s}", sole, 0.008)]
        return P
    item("COS_Shoes_Sneakers", shoe("sn", "white", "coral") + [part(f"sn_lace{s}{i}", (0.070, 0.012, 0.010), (0.111 * x, -0.125 + i * 0.026, 0.0955 + i * 0.003), f"foot.{s}", "coral", 0.003) for s, x in LR for i in range(2)]
         + [part(f"sn_side{s}{k}", (0.006, 0.075, 0.018), (0.111 * x + 0.082 * k, -0.045, 0.058), f"foot.{s}", "blue", 0.002) for s, x in LR for k in (1, -1)])
    item("COS_Shoes_Loafers", shoe("lo", "wood", "darkwood") + [part(f"lo_strap{s}", (0.110, 0.030, 0.014), (0.111 * x, -0.105, 0.098), f"foot.{s}", "darkwood", 0.004) for s, x in LR]
         + [part(f"lo_coin{s}", (0.026, 0.020, 0.010), (0.111 * x, -0.105, 0.105), f"foot.{s}", "gold", 0.003) for s, x in LR])
    bun = shoe("bu", "white", "coral", (0.186, 0.300, 0.108), 0.060)
    for s, x in LR:
        bun += [soft(f"bu_ear{s}{k}", [(0.100, 0.014, 0.012, 0.111 * x + 0.028 * k, -0.135), (0.150, 0.023, 0.014, 0.111 * x + 0.034 * k, -0.128), (0.205, 0.019, 0.012, 0.111 * x + 0.042 * k, -0.116), (0.230, 0.007, 0.007, 0.111 * x + 0.045 * k, -0.110)], f"foot.{s}", "white", verts=12) for k in (1, -1)]
        bun += [ball(f"bu_eye{s}{k}", 0.011, (0.111 * x + 0.034 * k, -0.186, 0.082), f"foot.{s}", "black") for k in (1, -1)] + [ball(f"bu_nose{s}", 0.013, (0.111 * x, -0.198, 0.064), f"foot.{s}", "coral", (1.2, 0.7, 0.9))]
    item("COS_Shoes_Bunny", bun)

    def boots(tag, swatch, trim, top, sole):
        P = shoe(tag, swatch, sole)
        for s, x in LR:
            c = 0.108 * x
            P += [soft(f"{tag}_shaft{s}", [(0.060, 0.094, 0.102, c, 0), (0.12, 0.096, 0.103, c, 0), (top - 0.02, 0.099, 0.106, c, 0), (top, 0.096, 0.102, c, 0)], f"shin.{s}", swatch, power=3.0),
                  soft(f"{tag}_rim{s}", [(top - 0.034, 0.1025, 0.1095, c, 0), (top - 0.012, 0.1025, 0.1095, c, 0)], f"shin.{s}", trim, power=3.0)]
        return P
    item("COS_Shoes_Cowboy", boots("cb", "darkwood", "mustard", 0.265, "black") + [part(f"cb_star{s}", (0.040, 0.012, 0.040), (0.108 * x, -0.1055, 0.175), f"shin.{s}", "gold", 0.003) for s, x in LR]
         + [part(f"cb_heel{s}", (0.10, 0.05, 0.034), (0.111 * x, 0.068, 0.018), f"foot.{s}", "black", 0.006) for s, x in LR])
    item("COS_Shoes_Wellies", boots("we", "mustard", "gold", 0.285, "charcoal"))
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


def build(female=False):
    global FEMALE
    import CHAR_Extras, CHAR_Hats
    FEMALE = female
    ensure_palette()
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    rig = build_rig()
    base = body(rig)
    cos = cosmetics(rig) + closet(rig) + CHAR_Extras.build(rig) + CHAR_Hats.build(rig) + npc_outfits(rig)
    return rig, base, cos
