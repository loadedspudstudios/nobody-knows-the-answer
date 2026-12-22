"""CHAR_Extras (P31-02, P31-03): hairstyles, the plain shoes, and the clothes that came with the female body.
Built by CHAR_Base.build(). Everything here is worn by both bodies and layers like the rest of the closet:
shells keep 6 mm or more off the body, neck pieces reach from 0.142 to 0.178 m in front."""
import bmesh, bpy, math
import nkta_helpers as nk
import CHAR_Base as cb
from CHAR_Base import soft, part, ball, plate, cyl, torso, upper_arm, forearm, thigh, shin, _bind, SKIN_SLOT, HAIR_SLOT

LR = (("L", 1), ("R", -1))
R90X = (math.radians(90), 0, 0)


def flare(name, rings, swatch, verts=40, pleats=0, power=3.0, slot=None):
    """An open skirt with thickness. It hangs from the hips and follows both legs further down, so it sways when
    you walk and folds when you sit. rings = [(z, half_x, half_y), ...] from hem to waist."""
    bm = bmesh.new()
    loops = []
    for z, hx, hy in rings:
        ring = []
        for i in range(verts):
            a = 2 * math.pi * (i + 0.5) / verts
            c, s = math.cos(a), math.sin(a)
            k = 1.0 + (0.045 if i % 2 else -0.02) * (1 if pleats else 0) * min(1.0, (rings[-1][0] - z) / 0.12)
            ring.append(bm.verts.new((k * hx * math.copysign(abs(c) ** (2 / power), c), k * hy * math.copysign(abs(s) ** (2 / power), s), z)))
        loops.append(ring)
    for lo, hi in zip(loops, loops[1:]):
        for i in range(verts):
            j = (i + 1) % verts
            bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    o = nk._mesh_object(name, bm)
    m = o.modifiers.new("Cloth", "SOLIDIFY")
    m.thickness, m.offset = 0.010, 1.0
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.modifier_apply(modifier="Cloth")
    nk.set_swatch(o, swatch)
    groups = {n: o.vertex_groups.new(name=n) for n in ("hips", "thigh.L", "thigh.R", "shin.L", "shin.R")}
    for v in o.data.vertices:
        leg = min(1.0, max(0.0, (0.63 - v.co.z) / 0.17))
        low = 0.9 * min(1.0, max(0.0, (0.34 - v.co.z) / 0.14))  # a long gown bends at the knee as well
        left = min(1.0, max(0.0, 0.5 + v.co.x / 0.16))
        for n, w in (("hips", 1 - leg), ("thigh.L", leg * left * (1 - low)), ("thigh.R", leg * (1 - left) * (1 - low)), ("shin.L", leg * left * low), ("shin.R", leg * (1 - left) * low)):
            if w > 0.001:
                groups[n].add([v.index], w, "REPLACE")
    return o


def legs(tag, swatch, slot=None, g=0.004):
    return [f(f"{tag}_{f.__name__}{s}", s, x, swatch, g) if not slot else _slot(f(f"{tag}_{f.__name__}{s}", s, x, swatch, g), slot, swatch) for s, x in LR for f in (thigh, shin)]


def shorts(tag, swatch):
    """What a skirt is lined with, so a high kick shows nothing."""
    return [cb.hips(f"{tag}_lining", swatch, 0.005)] + [soft(f"{tag}_lining{s}", [(0.415, 0.086, 0.093, 0.105 * x, 0), (0.44, 0.088, 0.095, 0.105 * x, 0), (0.57, 0.088, 0.098, 0.105 * x, 0)], f"thigh.{s}", swatch, power=3.0) for s, x in LR]


def _slot(o, slot, swatch):
    o.data.materials.append(cb.slot_material(slot, swatch))
    for p in o.data.polygons:
        p.material_index = len(o.data.materials) - 1
    return o


def collar(y=-0.15, sw="offwhite"):
    return [plate(f"x_collar{s}", [(0.004 * x, 1.085), (0.075 * x, 1.12), (0.092 * x, 1.075), (0.055 * x, 1.035)][::x], y, 0.022, "chest", sw) for s, x in LR]


# --- hair --------------------------------------------------------------------------------------------
def hair(name, *a, power=3.0, verts=24):
    return soft(name, *a, "head", "hair_brown", HAIR_SLOT, power, verts)


def cap():
    """The top of every hairstyle is the same, because every hat is made to sit on it."""
    return [hair("hair_top", [(1.462, 0.213, 0.198, 0, 0.006), (1.52, 0.212, 0.197, 0, 0.006), (1.565, 0.188, 0.172, 0, 0.006), (1.592, 0.130, 0.12, 0, 0.01), (1.60, 0.06, 0.055, 0, 0.01)])]


def fringe(swept=False):
    if not swept:
        return [part("fringe", (0.345, 0.055, 0.062), (0.01, -0.172, 1.492), "head", "hair_brown", 0.028, HAIR_SLOT)]
    bm = bmesh.new()  # parted on one side and combed over, hugging the front of the cap
    rings = []
    for i in range(19):
        x = -0.207 + 0.414 * i / 18
        y = 0.006 - 0.197 * max(0.0, 1 - (abs(x) / 0.212) ** 3) ** (1 / 3)
        t = (x + 0.105) / 0.31
        foot = 1.500 - (0.100 * t ** 1.5 if t > 0 else 0.075 * min(1.0, -t / 0.33) ** 1.3)
        rings.append([bm.verts.new((x * k, y + dy, z)) for k, dy, z in ((1.0, 0.012, foot), (1.03, -0.008, foot + 0.004), (1.05, -0.016, foot + 0.022), (1.035, -0.012, 1.525), (0.98, 0.02, 1.530))])
    for a, b in zip(rings, rings[1:]):
        for k in range(5):
            j = (k + 1) % 5
            bm.faces.new((a[k], b[k], b[j], a[j]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = nk._mesh_object("fringe", bm)
    nk.set_swatch(o, "hair_brown")
    return [_bind(o, "head", "hair_brown", HAIR_SLOT)]


def back(foot, wide=0.195, deep=0.0):
    """Hair down the back of the head, as far as `foot`."""
    return [hair("hair_back", [(foot, wide * 0.80, 0.040, 0, 0.150 + deep), (foot + 0.05, wide, 0.062, 0, 0.142 + deep), (1.38, 0.213, 0.085, 0, 0.122), (1.49, 0.213, 0.09, 0, 0.115)], verts=20)]


def locks(foot, fat=0.032):
    """Hair hanging over the ears, both sides, as far as `foot`."""
    return [hair(f"lock{s}", [(foot, fat * 0.7, 0.075, 0.200 * x, -0.005), (foot + 0.05, fat, 0.105, 0.208 * x, -0.005), (1.36, 0.034, 0.108, 0.207 * x, -0.005), (1.43, 0.024, 0.108, 0.203 * x, -0.005), (1.50, 0.015, 0.10, 0.199 * x, -0.005)], verts=18) for s, x in LR]


def wisps(foot):
    """A thin strand in front of each ear."""
    return [hair(f"wisp{s}", [(foot, 0.006, 0.008, 0.196 * x, -0.085), (foot + 0.07, 0.012, 0.022, 0.205 * x, -0.080), (1.42, 0.014, 0.036, 0.205 * x, -0.070), (1.50, 0.012, 0.045, 0.202 * x, -0.060)], verts=12) for s, x in LR]


def hairstyles(out):
    sideburns = lambda: [part(f"sideburn{x}", (0.026, 0.07, 0.14), (0.204 * x, -0.055, 1.42), "head", "hair_brown", 0.01, HAIR_SLOT) for x in (1, -1)]
    out("COS_Hair_Short", cap() + back(1.215) + fringe() + sideburns())
    out("COS_Hair_Bob", cap() + back(1.150, 0.215, 0.004) + locks(1.165) + fringe(True))
    out("COS_Hair_Ponytail", cap() + back(1.260) + wisps(1.255) + fringe(True)
        + [_bind(nk.torus("pt_tie", 0.040, 0.014, (0, 0.232, 1.43), "coral", (math.radians(65), 0, 0), verts=14), "head")]
        + [hair("pt_tail", [(1.075, 0.018, 0.018, 0, 0.268), (1.13, 0.050, 0.042, 0, 0.278), (1.24, 0.068, 0.058, 0, 0.285), (1.36, 0.060, 0.054, 0, 0.272), (1.44, 0.032, 0.034, 0, 0.238)], verts=14, power=2.2)])
    out("COS_Hair_Long", cap() + [hair("lg_back", [(0.985, 0.120, 0.030, 0, 0.190), (1.03, 0.185, 0.045, 0, 0.190), (1.15, 0.212, 0.058, 0, 0.176), (1.30, 0.216, 0.080, 0, 0.140), (1.49, 0.213, 0.09, 0, 0.115)], verts=20)]
        + locks(1.045, 0.034) + fringe(True))
    out("COS_Hair_Bun", cap() + back(1.225) + wisps(1.285) + fringe(True) + [ball("bn_bun", 0.088, (0, 0.262, 1.395), "head", "hair_brown", (1.1, 0.95, 1), HAIR_SLOT),
        _bind(nk.torus("bn_wrap", 0.052, 0.014, (0, 0.212, 1.40), "hair_brown", R90X, verts=16), "head", "hair_brown", HAIR_SLOT),
        part("bn_pencil", (0.30, 0.016, 0.016), (0, 0.275, 1.415), "head", "mustard", 0.004)])
    curls = cap()
    for k in range(11):  # round the sides and back, never above the line hats sit on
        a = math.radians(-18 + 216 * k / 10)
        for j, z in enumerate((1.20, 1.30, 1.40)):
            r = (0.066, 0.074, 0.066)[j]
            curls.append(ball(f"cu{k}{j}", r, (0.208 * math.cos(a), 0.012 + 0.175 * math.sin(a), z + 0.012 * (k % 2)), "head", "hair_brown", (1, 1, 1), HAIR_SLOT, (6, 5)))
    curls += [ball(f"cf{i}", 0.044, (x, -0.170, 1.508 - 0.010 * (i % 2)), "head", "hair_brown", (1, 0.75, 1), HAIR_SLOT, (6, 5)) for i, x in enumerate((-0.15, -0.09, -0.03, 0.03, 0.09, 0.15))]
    out("COS_Hair_Curly", curls)
    out("COS_Hair_Bald", [soft("skull", [(1.490, 0.193, 0.178), (1.535, 0.176, 0.162), (1.570, 0.135, 0.124), (1.590, 0.075, 0.070), (1.594, 0.03, 0.03)], "head", "skin_mid", SKIN_SLOT, 2.6, 28)])


# --- clothes -----------------------------------------------------------------------------------------
def clothes(out):
    out("COS_Shoes_Black", [part(f"shoe.{s}", (0.145, 0.255, 0.09), (0.11 * x, -0.045, 0.045), f"foot.{s}", "black", 0.036) for s, x in LR])

    # Tops
    bl = [torso("bl_top", "cream", 0.010, 0.66)]
    for s, x in LR:
        bl += [soft(f"bl_puff{s}", [(0.865, 0.070, 0.076, 0.289 * x, 0), (0.93, 0.094, 0.100, 0.287 * x, 0), (1.01, 0.096, 0.100, 0.270 * x, 0), (1.08, 0.076, 0.080, 0.232 * x, 0), (1.108, 0.044, 0.050, 0.200 * x, 0)], f"upper_arm.{s}", "cream"),
               forearm(f"bl_cuff{s}", s, x, "cream", 0.008), soft(f"bl_band{s}", [(0.655, 0.064, 0.068, 0.29 * x, 0), (0.690, 0.064, 0.068, 0.29 * x, 0)], f"forearm.{s}", "coral")]
    bl += [ball(f"bl_btn{i}", 0.009, (0, -0.154, 0.99 - i * 0.075), "chest", "gold", (1, 0.5, 1)) for i in range(4)]
    bl += [part(f"bl_ruffle{i}", (0.120 - 0.008 * i, 0.020, 0.024), (0, -0.152, 1.050 - i * 0.032), "chest", "white", 0.008) for i in range(3)]
    out("COS_Outfit_Blouse", bl + collar(-0.160, "cream"))

    bz = [torso("bz_coat", "navy", 0.015, 0.62), plate("bz_shirt", [(0, 0.80), (0.080, 1.08), (0.05, 1.11), (-0.05, 1.11), (-0.080, 1.08)], -0.150, 0.026, "chest", "white")]
    for s, x in LR:
        bz += [upper_arm(f"bz_sleeve{s}", s, x, "navy", 0.014), forearm(f"bz_cuff{s}", s, x, "navy", 0.011),
               soft(f"bz_pad{s}", [(1.045, 0.070, 0.082, 0.245 * x, 0), (1.085, 0.064, 0.074, 0.230 * x, 0), (1.118, 0.040, 0.050, 0.205 * x, 0)], f"upper_arm.{s}", "navy"),
               plate(f"bz_lapel{s}", [(0.010 * x, 0.785), (0.135 * x, 1.0), (0.108 * x, 1.022), (0.142 * x, 1.066), (0.098 * x, 1.114), (0.078 * x, 1.06)][::x], -0.160, 0.018, "chest", "blue"),
               ball(f"bz_btnA{s}", 0.011, (0.045 * x, -0.160, 0.765), "chest", "gold", (1, 0.5, 1)), ball(f"bz_btnB{s}", 0.011, (0.045 * x, -0.160, 0.715), "chest", "gold", (1, 0.5, 1)),
               part(f"bz_flap{s}", (0.080, 0.012, 0.022), (0.125 * x, -0.152, 0.755), "chest", "blue", 0.004)]
    out("COS_Outfit_Blazer", bz)

    def dress(tag, swatch, hem, sleeves=True):
        P = [torso(f"{tag}_top", swatch, 0.010, 0.675)] + legs(tag, "skin_mid", SKIN_SLOT) + shorts(tag, swatch)
        for s, x in LR:
            if sleeves:
                P.append(soft(f"{tag}_sl{s}", [(0.925, 0.086, 0.092, 0.288 * x, 0), (0.99, 0.090, 0.095, 0.275 * x, 0), (1.08, 0.076, 0.080, 0.232 * x, 0), (1.108, 0.044, 0.050, 0.200 * x, 0)], f"upper_arm.{s}", swatch))
                bare = (0.835, 0.93)
            else:
                P.append(soft(f"{tag}_strap{s}", [(1.045, 0.050, 0.108, 0.165 * x, 0), (1.095, 0.042, 0.098, 0.150 * x, 0), (1.118, 0.028, 0.080, 0.125 * x, 0)], "chest", swatch))
                bare = (0.835, 1.09)
            P += [_slot(upper_arm(f"{tag}_arm{s}", s, x, "skin_mid", 0.004), SKIN_SLOT, "skin_mid"), _slot(forearm(f"{tag}_fore{s}", s, x, "skin_mid", 0.004), SKIN_SLOT, "skin_mid")]
        return P
    dd = dress("dd", "sky", 0.31) + [flare("dd_skirt", [(0.300, 0.300, 0.250), (0.45, 0.262, 0.205), (0.60, 0.226, 0.160), (0.70, 0.206, 0.140), (0.735, 0.204, 0.138)], "sky", pleats=0),
                                     soft("dd_sash", [(0.700, 0.219, 0.152), (0.752, 0.221, 0.153)], "hips", "coral", power=3.8, verts=24)]
    dd += [ball(f"dd_dot{i}", 0.017, (x, -0.1535, z), "chest", "white", (1, 0.3, 1)) for i, (x, z) in enumerate(((-0.13, 0.80), (-0.045, 0.80), (0.045, 0.80), (0.13, 0.80), (-0.09, 0.87), (0, 0.87), (0.09, 0.87), (-0.14, 0.94), (-0.05, 0.94), (0.05, 0.94), (0.14, 0.94), (-0.095, 1.01), (0, 1.01), (0.095, 1.01)))]
    nk.paint(dd[-15 - 1], "white", lambda c, n: c.z < 0.325)  # a pale hem
    out("COS_Outfit_Dress", dd + collar(-0.158, "white"))

    gown = dress("gw", "red", 0.10, False) + [flare("gw_skirt", [(0.075, 0.262, 0.235), (0.20, 0.232, 0.200), (0.42, 0.226, 0.172), (0.60, 0.222, 0.155), (0.70, 0.206, 0.140), (0.735, 0.204, 0.138)], "red")]
    gown += [part("gw_neck", (0.150, 0.014, 0.050), (0, -0.146, 1.052), "chest", "red", 0.006)]
    gown += [ball(f"gw_seq{i}", 0.0075, (0.17 * math.sin(i * 2.4), -0.1535, 0.72 + (i % 12) * 0.026), "chest", "gold", (1, 0.4, 1)) for i in range(24)]
    gown += [soft("gw_belt", [(0.712, 0.219, 0.152), (0.738, 0.220, 0.152)], "hips", "gold", power=3.8, verts=24)]
    out("COS_Outfit_Gown", gown)

    # Bottoms
    bare = lambda tag, sw: legs(tag, "skin_mid", SKIN_SLOT) + shorts(tag, sw)
    waist = lambda tag, sw: soft(f"{tag}_band", [(0.668, 0.203, 0.135), (0.690, 0.204, 0.136)], "hips", sw, power=3.8, verts=24)
    out("COS_Pants_Pencil", bare("pc", "charcoal") + [flare("pc_skirt", [(0.330, 0.196, 0.128), (0.45, 0.206, 0.136), (0.57, 0.202, 0.134), (0.686, 0.200, 0.132)], "charcoal", power=3.4), waist("pc", "black"),
                                          part("pc_btn", (0.022, 0.012, 0.022), (0.115, -0.138, 0.655), "hips", "gold", 0.004)])
    pleat = flare("pl_skirt", [(0.355, 0.268, 0.222), (0.50, 0.236, 0.180), (0.62, 0.208, 0.146), (0.686, 0.199, 0.131)], "plant", verts=44, pleats=1)
    socks = [soft(f"pl_sock{s}", [(0.062, 0.077, 0.085, 0.108 * x, 0), (0.275, 0.0800, 0.0855, 0.108 * x, 0), (0.292, 0.0785, 0.0835, 0.108 * x, 0)], f"shin.{s}", "white", power=3.0) for s, x in LR]
    out("COS_Pants_Pleated", bare("pl", "plant") + [pleat, waist("pl", "darkwood")] + socks)
    lg = legs("lgg", "coral", None, 0.005) + [cb.hips("lgg_hips", "coral", 0.005)]
    for s, x in LR:
        lg += [part(f"lgg_flash{s}{i}", (0.006, 0.050, 0.022), ((0.108 + (0.0885 if z > 0.32 else 0.079)) * x, -0.02 + 0.02 * (i % 2), z), f"{'thigh' if z > 0.32 else 'shin'}.{s}", ("mustard", "mint", "sky")[i % 3], 0.002) for i, z in enumerate((0.50, 0.44, 0.38, 0.25, 0.19, 0.13))]
    out("COS_Pants_Leggings", lg)

    # Shoes. Heels have a foot of their own: a slope from the raised heel down to the toe.
    def feet(tag, raised):
        return [_bind(nk.extrude(f"{tag}_foot{s}", [(0.065, raised), (0.070, 0.115), (-0.045, 0.115), (-0.115, 0.050), (-0.118, 0.014), (-0.06, 0.016), (0.02, raised - 0.01)], 0.088, (0.109 * x, 0, 0), "skin_mid", 0.018, "X"), f"foot.{s}", "skin_mid", SKIN_SLOT) for s, x in LR]
    hl = feet("hl", 0.075)
    for s, x in LR:
        hl += [_bind(nk.extrude(f"hl_sole{s}", [(0.078, 0.070), (0.078, 0.092), (0.020, 0.080), (-0.065, 0.026), (-0.165, 0.018), (-0.165, 0.002), (-0.05, 0.004), (0.025, 0.058)], 0.112, (0.109 * x, 0, 0), "red", 0.006, "X"), f"foot.{s}", "red"),
               soft(f"hl_toe{s}", [(0.004, 0.058, 0.060, 0.109 * x, -0.115), (0.030, 0.060, 0.062, 0.109 * x, -0.112), (0.058, 0.050, 0.046, 0.109 * x, -0.100), (0.068, 0.036, 0.030, 0.109 * x, -0.092)], f"foot.{s}", "red", power=2.4),
               soft(f"hl_heel{s}", [(0.0, 0.014, 0.014, 0.109 * x, 0.060), (0.03, 0.016, 0.017, 0.109 * x, 0.058), (0.075, 0.036, 0.032, 0.109 * x, 0.045)], f"foot.{s}", "red"),
               soft(f"hl_cup{s}", [(0.068, 0.054, 0.034, 0.109 * x, 0.052), (0.105, 0.055, 0.032, 0.109 * x, 0.056), (0.125, 0.044, 0.022, 0.109 * x, 0.060)], f"foot.{s}", "red")]
    out("COS_Shoes_Heels", hl)
    fl = []
    for s, x in LR:
        fl += [part(f"fl_up{s}", (0.140, 0.262, 0.060), (0.110 * x, -0.046, 0.032), f"foot.{s}", "coral", 0.028),
               ball(f"fl_top{s}", 0.055, (0.109 * x, -0.045, 0.058), f"foot.{s}", "skin_mid", (0.95, 1.35, 0.55), SKIN_SLOT),
               part(f"fl_bowK{s}", (0.018, 0.018, 0.016), (0.110 * x, -0.128, 0.066), f"foot.{s}", "red", 0.004)]
        fl += [ball(f"fl_bow{s}{k}", 0.017, (0.110 * x + 0.020 * k, -0.128, 0.066), f"foot.{s}", "red", (1.1, 0.6, 0.7)) for k in (1, -1)]
    out("COS_Shoes_Flats", fl)
    kb = [part(f"kb_up{s}", (0.150, 0.265, 0.090), (0.110 * x, -0.046, 0.052), f"foot.{s}", "black", 0.036) for s, x in LR]
    for s, x in LR:
        c = 0.108 * x
        kb += [part(f"kb_heel{s}", (0.092, 0.060, 0.030), (0.110 * x, 0.055, 0.015), f"foot.{s}", "charcoal", 0.006), part(f"kb_sole{s}", (0.150, 0.16, 0.016), (0.110 * x, -0.095, 0.008), f"foot.{s}", "charcoal", 0.004),
               soft(f"kb_shaft{s}", [(0.060, 0.086, 0.094, c, 0), (0.18, 0.090, 0.097, c, 0), (0.285, 0.092, 0.098, c, 0), (0.300, 0.090, 0.095, c, 0)], f"shin.{s}", "black", power=3.0),
               soft(f"kb_strap{s}", [(0.235, 0.0945, 0.1015, c, 0), (0.258, 0.0945, 0.1015, c, 0)], f"shin.{s}", "charcoal", power=3.0),
               part(f"kb_buckle{s}", (0.012, 0.034, 0.034), (0.108 * x + 0.097 * x, -0.02, 0.246), f"shin.{s}", "gold", 0.004)]
    out("COS_Shoes_KneeBoots", kb)

    # Round the neck, on the face, on the head
    pearls = []
    for k in range(17):
        a = math.radians(200 + 140 * k / 16)
        pearls.append(ball(f"pe{k}", 0.018, (0.098 * math.cos(a), -0.166 if abs(math.cos(a)) < 0.80 else -0.146, 1.085 + 0.085 * (math.sin(a) + 0.34)), "chest", "cream"))
    out("COS_Neck_Pearls", pearls)
    out("COS_Neck_Scarf", [soft("sc_roll", [(1.075, 0.118, 0.118, 0, -0.006), (1.100, 0.140, 0.140, 0, -0.008), (1.128, 0.128, 0.128, 0, -0.004), (1.140, 0.10, 0.10)], "neck", "mint", verts=24),
                           ball("sc_knot", 0.030, (0.060, -0.158, 1.082), "chest", "mint", (1, 0.9, 1)),
                           plate("sc_tailA", [(0.045, 0.930), (0.110, 0.945), (0.082, 1.080), (0.052, 1.080)], -0.160, 0.032, "chest", "mint"),
                           plate("sc_tailB", [(0.095, 0.985), (0.150, 1.010), (0.085, 1.085), (0.062, 1.075)], -0.166, 0.024, "chest", "mint"),
                           plate("sc_stripe", [(0.049, 0.950), (0.107, 0.964), (0.104, 0.978), (0.050, 0.964)], -0.1775, 0.004, "chest", "coral")])
    cat = []
    for s, x in LR:
        cat += [plate(f"ce_frame{s}", [(0.016 * x, 1.372), (0.120 * x, 1.392), (0.186 * x, 1.432), (0.166 * x, 1.345), (0.138 * x, 1.300), (0.060 * x, 1.294), (0.028 * x, 1.325)][::x], -0.212, 0.020, "head", "red"),
                plate(f"ce_lens{s}", [(0.036 * x, 1.364), (0.118 * x, 1.378), (0.152 * x, 1.388), (0.146 * x, 1.345), (0.126 * x, 1.312), (0.066 * x, 1.308), (0.042 * x, 1.330)][::x], -0.223, 0.004, "head", "sky"),
                ball(f"ce_gem{s}", 0.009, (0.168 * x, -0.226, 1.405), "head", "gold"),
                part(f"ce_arm{s}", (0.014, 0.22, 0.018), (0.206 * x, -0.105, 1.385), "head", "red", 0.005), part(f"ce_hinge{s}", (0.050, 0.014, 0.018), (0.186 * x, -0.208, 1.385), "head", "red", 0.004)]
    out("COS_Acc_CatEye", cat + [part("ce_bridge", (0.05, 0.016, 0.014), (0, -0.215, 1.355), "head", "red", 0.004)])
    out("COS_Acc_Hoops", [_bind(nk.torus(f"ho{s}", 0.042, 0.008, (0.226 * x, 0.0, 1.222), "gold", (0, math.radians(90), 0), verts=20), "head") for s, x in LR] + [ball(f"hos{s}", 0.013, (0.226 * x, 0, 1.268), "head", "gold") for s, x in LR])
    bow = [ball("bo_knot", 0.040, (0, -0.02, 1.640), "head", "coral", (1, 0.8, 1.0)), _bind(nk.torus("bo_band", 0.222, 0.014, (0, -0.02, 1.385), "coral", R90X, (8, 172), 20, 8), "head")]
    for s, x in LR:
        bow += [plate(f"bo_wing{s}", [(0.02 * x, 1.625), (0.165 * x, 1.560), (0.195 * x, 1.640), (0.165 * x, 1.735), (0.02 * x, 1.660)][::x], -0.02, 0.055, "head", "coral"),
                plate(f"bo_fold{s}", [(0.04 * x, 1.636), (0.12 * x, 1.625), (0.13 * x, 1.642), (0.12 * x, 1.660), (0.04 * x, 1.650)][::x], -0.050, 0.010, "head", "red")]
    out("COS_Hat_Bow", bow)
    brim = nk.lathe("su_brim", [(0.20, 1.505), (0.33, 1.500), (0.45, 1.470), (0.475, 1.462), (0.472, 1.472), (0.45, 1.484), (0.33, 1.516), (0.20, 1.522)], verts=40, swatch="khaki", caps=False)
    for v in brim.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        v.co.z += max(0.0, r - 0.25) * 0.22 * math.sin(3 * math.atan2(v.co.y, v.co.x) + 0.6)
    out("COS_Hat_Sun", [_bind(brim, "head"), soft("su_crown", [(1.505, 0.228, 0.216), (1.58, 0.224, 0.212), (1.655, 0.190, 0.178), (1.690, 0.11, 0.10), (1.697, 0.04, 0.04)], "head", "khaki", verts=28),
                        soft("su_band", [(1.522, 0.234, 0.222), (1.565, 0.231, 0.219)], "head", "coral", verts=28)]
        + [ball(f"su_petal{k}", 0.024, (0.185 + 0.004, -0.150 + 0.030 * math.cos(k * 1.2566), 1.560 + 0.030 * math.sin(k * 1.2566)), "head", "white", (0.6, 1, 1)) for k in range(5)] + [ball("su_eye", 0.017, (0.202, -0.150, 1.560), "head", "mustard")])


def build(rig):
    made = []
    out = lambda name, pieces: made.append(cb.finish(name, pieces, rig))
    hairstyles(out)
    clothes(out)
    return made
