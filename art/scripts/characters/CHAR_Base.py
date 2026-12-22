"""CHAR_Base: scripted low-poly character mockup (P2-01) with rigid-part rig and swappable cosmetics.

Run inside Blender (Blender MCP) after nkta_helpers is importable. Call build().
Produces one armature 'CHAR_Rig' with:
  - CHAR_Base mesh (body). Material slots: palette, MAT_NKTA_Skin, MAT_NKTA_Hair
    (Godot overrides the Skin/Hair slot colors for the 3 skin tones and 3 hair colors).
  - 8 cosmetic meshes (COS_*). Godot toggles visibility. "No hat" = hide both hats.
  - 4 office character outfits (COS_NPC_*, P19-04), hidden on players.
Each body part is skinned 100% to one bone (chunky, rigid-limb style, no weight painting needed).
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


def part(name, size, center, bone, swatch, bevel=0.0, slot=None):
    """center = true centre of the box (x, y, z)."""
    o = nk.box(name, size, (center[0], center[1], center[2] - size[2] / 2), swatch, bevel)
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    if slot:
        o.data.materials.append(slot_material(slot, swatch))
        for p in o.data.polygons:
            p.material_index = 1
    return o


def cyl(name, r, depth, center, bone, swatch, verts=10, rot=(0, 0, 0)):
    o = nk.cylinder(name, r, depth, (center[0], center[1], center[2] - depth / 2), verts, swatch, rot)
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    return o


def finish(name, pieces, rig):
    o = nk.join(name, pieces)
    nk.flat_shade(o)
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
    for s, x in (("L", 1), ("R", -1)):
        P += [
            part(f"shoe.{s}", (0.13, 0.24, 0.08), (0.11 * x, -0.04, 0.04), f"foot.{s}", "wood", 0.02),
            part(f"shin.{s}", (0.13, 0.14, 0.23), (0.11 * x, 0, 0.195), f"shin.{s}", "charcoal", 0.015),
            part(f"thigh.{s}", (0.15, 0.16, 0.26), (0.11 * x, 0, 0.43), f"thigh.{s}", "charcoal", 0.015),
            part(f"uparm.{s}", (0.11, 0.12, 0.23), (0.29 * x, 0, 0.97), f"upper_arm.{s}", "offwhite", 0.015),
            part(f"forearm.{s}", (0.10, 0.11, 0.21), (0.29 * x, 0, 0.76), f"forearm.{s}", "offwhite", 0.015),
            part(f"hand.{s}", (0.13, 0.12, 0.14), (0.29 * x, 0, 0.59), f"hand.{s}", "skin_mid", 0.035, SKIN_SLOT),
            part(f"ear.{s}", (0.035, 0.07, 0.09), (0.215 * x, 0.01, 1.32), "head", "skin_mid", 0.012, SKIN_SLOT),
            part(f"eyewhite.{s}", (0.075, 0.012, 0.09), (0.085 * x, -0.193, 1.35), "head", "offwhite", 0.01),
            part(f"pupil.{s}", (0.035, 0.012, 0.045), (0.075 * x, -0.199, 1.345), "head", "charcoal"),
            part(f"brow.{s}", (0.09, 0.016, 0.022), (0.09 * x, -0.195, 1.42), "head", "hair_dark"),
        ]
    P += [
        part("hips", (0.38, 0.24, 0.16), (0, 0, 0.63), "hips", "charcoal", 0.02),
        part("belt", (0.39, 0.25, 0.035), (0, 0, 0.70), "hips", "wood"),
        part("chest", (0.44, 0.28, 0.42), (0, 0, 0.90), "chest", "offwhite", 0.04),
        cyl("neck", 0.07, 0.06, (0, 0, 1.13), "neck", "skin_mid"),
        part("head", (0.40, 0.38, 0.40), (0, 0, 1.34), "head", "skin_mid", 0.08, SKIN_SLOT),
        part("nose", (0.06, 0.05, 0.07), (0, -0.205, 1.29), "head", "skin_mid", 0.015, SKIN_SLOT),
        part("mouth", (0.10, 0.012, 0.016), (0, -0.193, 1.215), "head", "charcoal"),
        part("hair_top", (0.42, 0.40, 0.10), (0, 0.01, 1.53), "head", "hair_brown", 0.035, HAIR_SLOT),
        part("hair_back", (0.42, 0.10, 0.28), (0, 0.16, 1.41), "head", "hair_brown", 0.025, HAIR_SLOT),
        part("hair_fringe", (0.34, 0.06, 0.06), (0, -0.18, 1.49), "head", "hair_brown", 0.015, HAIR_SLOT),
    ]
    return finish("CHAR_Base", P, rig)


def cosmetics(rig):
    out = []
    R90X = (math.radians(90), 0, 0)
    LR = (("L", 1), ("R", -1))
    # Hats ("no hat" = both hidden)
    out.append(finish("COS_Hat_Fedora", [
        cyl("brim", 0.33, 0.025, (0, 0, 1.56), "head", "charcoal", 12),
        cyl("crown", 0.22, 0.17, (0, 0, 1.655), "head", "charcoal", 10),
        cyl("band", 0.225, 0.045, (0, 0, 1.595), "head", "coral", 10),
    ], rig))
    out.append(finish("COS_Hat_Cap", [
        cyl("cap", 0.225, 0.12, (0, 0.01, 1.60), "head", "blue", 10),
        part("visor", (0.26, 0.18, 0.025), (0, -0.27, 1.555), "head", "blue", 0.01),
        part("button", (0.04, 0.04, 0.02), (0, 0.01, 1.665), "head", "offwhite"),
    ], rig))
    # Outfits
    tie = [part("knot", (0.06, 0.03, 0.05), (0, -0.15, 1.07), "chest", "coral"),
           part("tie", (0.08, 0.02, 0.28), (0, -0.15, 0.90), "chest", "coral")]
    tie += [part(f"stripe{i}", (0.082, 0.022, 0.025), (0, -0.151, 0.99 - i * 0.07), "chest", "mustard") for i in range(4)]
    tie += [part(f"collar{s}", (0.09, 0.02, 0.05), (0.055 * x, -0.145, 1.09), "chest", "offwhite") for s, x in LR]
    out.append(finish("COS_Outfit_ShirtTie", tie, rig))

    haw = [part("shirt", (0.46, 0.30, 0.40), (0, 0, 0.91), "chest", "coral", 0.04)]
    haw += [part(f"sleeve.{s}", (0.125, 0.135, 0.15), (0.29 * x, 0, 1.01), f"upper_arm.{s}", "coral", 0.015) for s, x in LR]
    for i, (fx, fz, sw) in enumerate([(-0.12, 1.0, "mint"), (0.08, 0.93, "mustard"), (-0.04, 0.80, "mint"),
                                      (0.15, 0.78, "mustard"), (0.14, 1.03, "mint"), (-0.15, 0.82, "offwhite")]):
        haw.append(part(f"flower{i}", (0.06, 0.012, 0.06), (fx, -0.152, fz), "chest", sw))
    out.append(finish("COS_Outfit_Hawaiian", haw, rig))

    tr = [part("coat", (0.47, 0.31, 0.43), (0, 0, 0.905), "chest", "khaki", 0.04),
          part("skirt", (0.43, 0.30, 0.36), (0, 0, 0.56), "hips", "khaki", 0.02),
          part("tbelt", (0.48, 0.32, 0.04), (0, 0, 0.73), "chest", "wood"),
          part("buckle", (0.06, 0.012, 0.045), (0, -0.162, 0.73), "chest", "mustard")]
    for s, x in LR:
        tr += [part(f"lapel.{s}", (0.09, 0.02, 0.18), (0.07 * x, -0.157, 1.02), "chest", "wood"),
               part(f"tsleeve.{s}", (0.125, 0.135, 0.24), (0.29 * x, 0, 0.97), f"upper_arm.{s}", "khaki", 0.015),
               part(f"tforearm.{s}", (0.115, 0.125, 0.19), (0.29 * x, 0, 0.765), f"forearm.{s}", "khaki", 0.015)]
    out.append(finish("COS_Outfit_Trench", tr, rig))
    # Accessories
    gl = []
    for s, x in LR:
        gl += [cyl(f"frame.{s}", 0.08, 0.02, (0.09 * x, -0.21, 1.35), "head", "charcoal", 10, R90X),
               cyl(f"lens.{s}", 0.065, 0.022, (0.09 * x, -0.212, 1.35), "head", "mint", 10, R90X),
               part(f"arm.{s}", (0.015, 0.21, 0.015), (0.2 * x, -0.105, 1.36), "head", "charcoal")]
    gl.append(part("bridge", (0.04, 0.015, 0.015), (0, -0.214, 1.36), "head", "charcoal"))
    out.append(finish("COS_Acc_Glasses", gl, rig))
    out.append(finish("COS_Acc_Lanyard", [
        part("strapL", (0.025, 0.012, 0.22), (0.06, -0.146, 1.00), "chest", "blue"),
        part("strapR", (0.025, 0.012, 0.22), (-0.06, -0.146, 1.00), "chest", "blue"),
        part("clip", (0.03, 0.015, 0.03), (0, -0.148, 0.885), "chest", "charcoal"),
        part("badge", (0.10, 0.012, 0.13), (0, -0.150, 0.81), "chest", "offwhite"),
        part("photo", (0.04, 0.014, 0.05), (-0.02, -0.153, 0.82), "chest", "blue"),
    ], rig))
    hs = [part("band_top", (0.36, 0.05, 0.03), (0, 0, 1.59), "head", "charcoal")]
    for s, x in LR:
        hs += [part(f"band_side.{s}", (0.03, 0.05, 0.22), (0.225 * x, 0, 1.47), "head", "charcoal"),
               cyl(f"cup.{s}", 0.065, 0.045, (0.235 * x, 0, 1.33), "head", "charcoal", 10, (0, math.radians(90), 0))]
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

    def shell(tag, swatch, forearm=True, legs=None):
        P = [part(f"{tag}_chest", (0.465, 0.305, 0.41), (0, 0, 0.905), "chest", swatch, 0.04)]
        for s, x in LR:
            P.append(part(f"{tag}_sleeve{s}", (0.128, 0.138, 0.24), (0.29 * x, 0, 0.97), f"upper_arm.{s}", swatch, 0.015))
            if forearm:
                P.append(part(f"{tag}_cuff{s}", (0.116, 0.126, 0.185), (0.29 * x, 0, 0.772), f"forearm.{s}", swatch, 0.015))
            if legs:
                P += [part(f"{tag}_thigh{s}", (0.165, 0.178, 0.262), (0.111 * x, 0, 0.43), f"thigh.{s}", legs, 0.015),
                      part(f"{tag}_shin{s}", (0.148, 0.158, 0.20), (0.111 * x, 0, 0.20), f"shin.{s}", legs, 0.015)]
        if legs:
            P.append(part(f"{tag}_hips", (0.405, 0.265, 0.175), (0, 0, 0.632), "hips", legs, 0.02))
        return P

    # Mort, the Janitor: slate-blue coverall, flat cap, big moustache, a ring of keys nobody has ever counted.
    j = shell("ja", "steel", legs="steel")
    j += [part("ja_zip", (0.022, 0.012, 0.36), (0, -0.156, 0.90), "chest", "charcoal"),
          part("ja_patch", (0.12, 0.012, 0.055), (0.115, -0.156, 1.0), "chest", "offwhite"),
          part("ja_name", (0.08, 0.010, 0.014), (0.115, -0.163, 1.0), "chest", "red"),
          part("ja_belt", (0.415, 0.275, 0.035), (0, 0, 0.705), "hips", "black"),
          cyl("ja_ring", 0.045, 0.012, (-0.215, -0.03, 0.635), "hips", "gold", 10, R90Y),
          part("ja_key1", (0.014, 0.022, 0.08), (-0.218, -0.045, 0.565), "hips", "gold"),
          part("ja_key2", (0.014, 0.022, 0.07), (-0.218, -0.010, 0.57), "hips", "mustard"),
          part("ja_rag", (0.09, 0.02, 0.15), (0.09, 0.145, 0.60), "hips", "coral"),
          cyl("ja_cap", 0.232, 0.085, (0, 0.01, 1.595), "head", "navy", 10),
          part("ja_visor", (0.28, 0.12, 0.025), (0, -0.245, 1.565), "head", "navy", 0.01)]
    j += [part(f"ja_tache{s}", (0.085, 0.035, 0.045), (0.042 * x, -0.21, 1.245), "head", "offwhite", 0.012) for s, x in LR]
    out.append(finish("COS_NPC_Janitor", j, rig))

    # Dolores, the Receptionist: coral blazer, cream blouse, brooch, scarf and a very high bun.
    r = shell("re", "coral")
    r += [part("re_blouse", (0.13, 0.012, 0.30), (0, -0.155, 0.96), "chest", "cream"),
          part("re_skirt", (0.425, 0.285, 0.30), (0, 0, 0.575), "hips", "navy", 0.02),
          part("re_scarf", (0.22, 0.24, 0.05), (0, -0.01, 1.125), "neck", "mint", 0.015),
          part("re_knot", (0.06, 0.04, 0.09), (0.05, -0.155, 1.075), "chest", "mint", 0.01),
          cyl("re_brooch", 0.026, 0.012, (0.15, -0.158, 1.03), "chest", "gold", 8, R90X),
          cyl("re_bunbase", 0.135, 0.07, (0, 0.05, 1.605), "head", "hair_ginger", 10),
          cyl("re_bun", 0.10, 0.10, (0, 0.05, 1.68), "head", "hair_ginger", 10),
          part("re_pencil", (0.30, 0.018, 0.018), (0, 0.05, 1.655), "head", "mustard")]
    r += [part(f"re_lapel{s}", (0.05, 0.018, 0.26), (0.088 * x, -0.159, 0.98), "chest", "red") for s, x in LR]
    r += [part(f"re_ear{s}", (0.022, 0.022, 0.05), (0.232 * x, 0.0, 1.245), "head", "gold") for s, x in LR]
    out.append(finish("COS_NPC_Receptionist", r, rig))

    # Desmond from IT: green hoodie, tool belt, cable over the shoulder.
    t = shell("it", "plant")
    t += [part("it_pocket", (0.26, 0.014, 0.11), (0, -0.158, 0.80), "chest", "charcoal", 0.005),
          part("it_hood", (0.30, 0.12, 0.13), (0, 0.17, 1.07), "chest", "plant", 0.04),
          part("it_belt", (0.415, 0.275, 0.05), (0, 0, 0.695), "hips", "wood"),
          part("it_pouch", (0.045, 0.12, 0.13), (0.222, -0.02, 0.62), "hips", "wood", 0.01),
          part("it_driver", (0.022, 0.022, 0.09), (0.222, -0.04, 0.71), "hips", "red"),
          part("it_tester", (0.05, 0.09, 0.12), (-0.225, -0.02, 0.62), "hips", "mustard", 0.008),
          part("it_beanie", (0.435, 0.415, 0.13), (0, 0.01, 1.555), "head", "navy", 0.05),
          part("it_beanband", (0.445, 0.425, 0.045), (0, 0.01, 1.505), "head", "mustard", 0.012)]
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
