"""CHAR_Hats (P31-05): the ridiculous hats. Built by CHAR_Base.build() as COS_Hat_* meshes.

They all sit on the same hair cap (top at 1.60, 0.213 wide), or swallow the whole head (HEAD in PLAN: Godot hides hair and
face items under those, see Closet.HIDES). Pieces on the "spin" and "tail" bones are moved in game by src/player/hat_fx.gd,
which also adds the lights. Pieces in GLOW_SLOT shine by themselves.
"""
import math
import nkta_helpers as nk
import CHAR_Base as cb
from CHAR_Base import soft, part, ball, plate, cyl, _bind, GLOW_SLOT

# docs/06_Model_Pipeline.md: the plan comes before the geometry. Heights are above the floor on a 1.60 m character.
PLAN = {
    "Cat":     {"idea": "Biscuit has decided this is a bed", "top": 1.90, "read": "loaf, ears, bored eyes, paws over your forehead", "moves": "tail swings", "swatches": "hair_ginger, hair_brown, cream"},
    "Cone":    {"idea": "borrowed from the car park", "top": 2.08, "read": "orange cone, two white bands, square foot", "moves": "-", "swatches": "coral, white, charcoal"},
    "Pumpkin": {"idea": "HEAD. Nobody will recognise you", "top": 1.75, "read": "ribs, carved grin, lit from inside", "moves": "candle light flickers", "swatches": "hair_ginger, plant, glow"},
    "Santa":   {"idea": "it is always December in accounts", "top": 1.85, "read": "red cone fallen to one side, white fur, bobble", "moves": "-", "swatches": "red, white"},
    "Disco":   {"idea": "you are the party", "top": 2.02, "read": "mirror ball on a brass stand", "moves": "ball turns, coloured beams sweep the room", "swatches": "steel, white, sky, gold, glow"},
    "Duck":    {"idea": "somebody to talk code with", "top": 1.98, "read": "fat yellow body, orange bill", "moves": "-", "swatches": "mustard, coral"},
    "Plunger": {"idea": "a plumbing accident", "top": 2.10, "read": "red cup stuck on, stick straight up", "moves": "-", "swatches": "red, wood"},
    "Cake":    {"idea": "it is somebody's birthday, legally", "top": 1.98, "read": "two tiers, dripping icing, three candles", "moves": "candle light flickers", "swatches": "cream, coral, glow"},
    "Shark":   {"idea": "HAIR. It got as far as the eyebrows", "top": 2.12, "read": "tail in the air, teeth round your head", "moves": "-", "swatches": "steel, white"},
    "Cactus":  {"idea": "low maintenance friend", "top": 2.05, "read": "terracotta pot, two arms, pink flower", "moves": "-", "swatches": "coral, plant"},
    "Siren":   {"idea": "nee-naw", "top": 1.80, "read": "blue and red dome on a chrome foot", "moves": "red and blue lights go round", "swatches": "steel, glow"},
    "Saucer":  {"idea": "they came for the intern", "top": 2.02, "read": "silver disc, glass dome, green pilot, lamps", "moves": "disc turns, green beam", "swatches": "steel, sky, plant, glow"},
}
LR = (("L", 1), ("R", -1))
R90X = (math.radians(90), 0, 0)


def glow(o):
    o.data.materials.append(cb.slot_material(GLOW_SLOT, "mustard"))
    for p in o.data.polygons:
        p.material_index = len(o.data.materials) - 1
    return o


def ring(name, profile, bone, swatch, verts=32, caps=True):
    return _bind(nk.lathe(name, profile, verts=verts, swatch=swatch, caps=caps), bone, swatch)


def flame(name, x, y, z):
    return [glow(ball(name, 0.017, (x, y, z), "head", "mustard", (0.8, 0.8, 1.5))), glow(ball(name + "_tip", 0.009, (x, y, z + 0.024), "head", "coral", (0.8, 0.8, 1.7)))]


def cat():
    F, S, B = "hair_ginger", "hair_brown", "cream"
    P = [soft("ct_body", [(1.575, 0.150, 0.165, 0, 0.045), (1.61, 0.192, 0.205, 0, 0.045), (1.68, 0.195, 0.205, 0, 0.05), (1.74, 0.160, 0.172, 0, 0.06), (1.77, 0.09, 0.10, 0, 0.07)], "head", F, power=2.4, verts=24),
         soft("ct_head", [(1.640, 0.075, 0.070, 0, -0.155), (1.670, 0.112, 0.098, 0, -0.155), (1.735, 0.122, 0.104, 0, -0.152), (1.790, 0.105, 0.090, 0, -0.148), (1.812, 0.060, 0.05, 0, -0.145)], "head", F, power=2.8, verts=22),
         ball("ct_muzzle", 0.045, (0, -0.250, 1.692), "head", B, (1.25, 0.6, 0.8)), ball("ct_nose", 0.013, (0, -0.280, 1.708), "head", "coral", (1.2, 0.7, 0.8)),
         ball("ct_chest", 0.075, (0, -0.165, 1.630), "head", B, (1.3, 0.9, 0.7))]
    for s, x in LR:
        P += [_bind(nk.extrude(f"ct_ear{s}", [(0.040 * x, 1.785), (0.112 * x, 1.770), (0.098 * x, 1.875)][::x], 0.034, (0, -0.145, 0), F), "head"),
              _bind(nk.extrude(f"ct_earin{s}", [(0.056 * x, 1.795), (0.098 * x, 1.786), (0.092 * x, 1.850)][::x], 0.010, (0, -0.164, 0), "coral"), "head"),
              ball(f"ct_eye{s}", 0.024, (0.052 * x, -0.243, 1.742), "head", "gold", (1, 0.45, 0.80)), ball(f"ct_pupil{s}", 0.013, (0.050 * x, -0.2535, 1.740), "head", "black", (0.65, 0.4, 1.1)),
              part(f"ct_lid{s}", (0.056, 0.020, 0.018), (0.052 * x, -0.246, 1.762), "head", F, 0.006),
              soft(f"ct_paw{s}", [(1.505, 0.022, 0.020, 0.100 * x, -0.212), (1.520, 0.034, 0.030, 0.100 * x, -0.212), (1.58, 0.032, 0.034, 0.100 * x, -0.200), (1.65, 0.036, 0.040, 0.100 * x, -0.150)], "head", F),
              ball(f"ct_sock{s}", 0.036, (0.100 * x, -0.216, 1.522), "head", B, (1, 0.95, 0.75))]
        P += [part(f"ct_whisk{s}{i}", (0.080, 0.003, 0.003), (0.085 * x, -0.262, 1.700 - 0.014 * i), "head", "white", 0.001) for i in range(2)]
    P += [part(f"ct_stripe{i}", (w, 0.030, 0.020), (0, y, z), "head", S, 0.008) for i, (y, z, w) in enumerate(((0.0, 1.758, 0.15), (0.07, 1.768, 0.15), (0.14, 1.752, 0.15), (-0.148, 1.810, 0.030)))]
    tail = [(0.17, 1.64, 0.040), (0.215, 1.655, 0.038), (0.25, 1.690, 0.036), (0.268, 1.735, 0.034), (0.268, 1.785, 0.033), (0.252, 1.830, 0.031), (0.232, 1.865, 0.027)]
    for i, (y, z, r) in enumerate(tail):
        P.append(ball(f"ct_tail{i}", r, (0, y, z), "tail", B if i == 6 else S if i % 2 else F, (1, 1, 1.15)))
    return P


def cone():
    P = [part("cn_foot", (0.47, 0.47, 0.035), (0, 0.006, 1.612), "head", "charcoal", 0.012),
         ring("cn_cone", [(0.195, 1.628), (0.185, 1.655), (0.036, 2.060), (0.022, 2.072)], "head", "coral")]
    r = lambda z: 0.185 - (z - 1.655) * (0.149 / 0.405) + 0.004
    P += [ring(f"cn_band{i}", [(r(a), a), (r(b), b)], "head", "white", caps=False) for i, (a, b) in enumerate(((1.725, 1.800), (1.875, 1.930)))]
    return P + [part("cn_tag", (0.075, 0.006, 0.026), (0.12, -0.2315, 1.612), "head", "white", 0.002)]


def pumpkin():
    body = soft("pk_body", [(1.105, 0.115, 0.115), (1.125, 0.205, 0.200), (1.19, 0.288, 0.280), (1.30, 0.325, 0.316), (1.40, 0.327, 0.318), (1.50, 0.300, 0.292), (1.58, 0.235, 0.228), (1.625, 0.150, 0.146), (1.618, 0.06, 0.06)], "head", "hair_ginger", power=2.0, verts=60)
    for v in body.data.vertices:  # ten ribs
        a = math.atan2(v.co.y, v.co.x)
        k = 1 - 0.075 * (1 - abs(math.cos(5 * a))) ** 2
        v.co.x *= k
        v.co.y *= k
    P = [body, soft("pk_stem", [(1.595, 0.052, 0.052), (1.63, 0.034, 0.034), (1.69, 0.028, 0.028, 0.012, 0), (1.735, 0.032, 0.032, 0.034, 0)], "head", "plant", verts=10),
         soft("pk_vine", [(1.612, 0.070, 0.070), (1.626, 0.050, 0.050)], "head", "plant", verts=12)]

    def carve(tag, pts):
        cx, cz = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
        rim = [(cx + (x - cx) * 1.20 + math.copysign(0.004, x - cx), cz + (z - cz) * 1.20 + math.copysign(0.004, z - cz)) for x, z in pts]
        out = []
        for name, outline, sw, off in ((tag + "_rim", rim, "darkwood", 0.0), (tag + "_lit", pts, "mustard", 0.006)):
            o = nk.extrude(name, outline, 0.05, (0, 0, 0), sw)
            for v in o.data.vertices:  # wrapped round the front of the pumpkin
                z = v.co.z
                r = 0.318 * math.sqrt(max(0.05, 1 - ((z - 1.36) / 0.30) ** 2)) + 0.004
                v.co.y -= math.sqrt(max(0.0, r * r - v.co.x ** 2)) - 0.022 + off
            out.append(_bind(o, "head"))
        glow(out[1])
        return out
    for s, x in LR:
        P += carve(f"pk_eye{s}", [(0.040 * x, 1.385), (0.140 * x, 1.400), (0.105 * x, 1.480)][::x])
    P += carve("pk_nose", [(-0.024, 1.325), (0.024, 1.325), (0, 1.365)])
    grin = [(-0.175, 1.275), (-0.120, 1.205), (-0.075, 1.185), (-0.068, 1.215), (-0.030, 1.212), (-0.024, 1.176), (0.024, 1.176), (0.030, 1.212), (0.068, 1.215), (0.075, 1.185), (0.120, 1.205), (0.175, 1.275),
            (0.115, 1.250), (0.108, 1.226), (0.070, 1.238), (0.062, 1.262), (-0.062, 1.262), (-0.070, 1.238), (-0.108, 1.226), (-0.115, 1.250)]
    lower = [(-0.175, 1.280), (-0.100, 1.208), (0.0, 1.184), (0.100, 1.208), (0.175, 1.280), (0.090, 1.250), (0.0, 1.238), (-0.090, 1.250)]
    P += carve("pk_grin", lower)
    P += [_wrap(plate(f"pk_tooth{i}", [(tx - 0.017, tz - 0.016), (tx + 0.017, tz - 0.016), (tx + 0.017, tz + 0.016), (tx - 0.017, tz + 0.016)], 0, 0.05, "head", "hair_ginger"), 0.012) for i, (tx, tz) in enumerate(((-0.055, 1.243), (0.050, 1.244), (0.0, 1.190)))]
    return P


def _wrap(o, off):
    for v in o.data.vertices:
        r = 0.318 * math.sqrt(max(0.05, 1 - ((v.co.z - 1.36) / 0.30) ** 2)) + 0.004
        v.co.y -= math.sqrt(max(0.0, r * r - v.co.x ** 2)) - 0.022 + off
    return o


def santa():
    return [soft("sa_cone", [(1.500, 0.226, 0.212, 0, 0.006), (1.58, 0.222, 0.208, 0.004, 0.006), (1.66, 0.190, 0.178, 0.020, 0.008), (1.735, 0.140, 0.132, 0.060, 0.010), (1.785, 0.095, 0.090, 0.115, 0.012), (1.805, 0.060, 0.060, 0.170, 0.014), (1.795, 0.035, 0.040, 0.215, 0.016)], "head", "red", verts=26, power=2.2),
            soft("sa_droop", [(1.655, 0.026, 0.026, 0.262, 0.016), (1.70, 0.036, 0.038, 0.252, 0.016), (1.76, 0.050, 0.048, 0.225, 0.015), (1.795, 0.042, 0.044, 0.195, 0.014)], "head", "red", verts=14, power=2.2),
            soft("sa_fur", [(1.452, 0.226, 0.214, 0, 0.003), (1.472, 0.252, 0.240, 0, 0.003), (1.515, 0.256, 0.244, 0, 0.003), (1.545, 0.232, 0.220, 0, 0.004)], "head", "white", power=2.6, verts=28),
            ball("sa_bobble", 0.056, (0.268, 0.016, 1.625), "head", "white")]


def disco():
    P = [ring("dc_foot", [(0.150, 1.585), (0.155, 1.600), (0.110, 1.622), (0.040, 1.634)], "head", "gold"), cyl("dc_pin", 0.016, 0.07, (0, 0, 1.655), "head", "gold"),
         cyl("dc_cap", 0.034, 0.020, (0, 0, 2.008), "spin", "gold", 16), cyl("dc_capB", 0.040, 0.016, (0, 0, 1.678), "spin", "gold", 16),
         ball("dc_core", 0.160, (0, 0, 1.845), "spin", "charcoal")]
    R, rows, n = 0.166, 11, 0
    for i in range(1, rows):  # little mirrors with dark gaps
        t0, t1 = math.pi * (i - 0.40) / rows - math.pi / rows * 0.02, math.pi * (i + 0.42) / rows
        cols = max(6, round(24 * math.sin(math.pi * i / rows)))
        quads, tint = [], []
        for j in range(cols):
            a0, a1 = 2 * math.pi * (j + 0.07) / cols, 2 * math.pi * (j + 0.93) / cols
            quads.append([(R * math.sin(t) * math.cos(a), R * math.sin(t) * math.sin(a), 1.845 + R * math.cos(t)) for t, a in ((t0, a0), (t1, a0), (t1, a1), (t0, a1))])
        for j, q in enumerate(quads):
            n += 1
            sw = ("white", "steel", "sky", "steel", "white", "sky", "steel")[(n * 5 + i) % 7]
            tint.append(("coral", "mustard", "mint", "blue")[(n // 9) % 4] if n % 9 == 0 else sw)
        import bmesh
        for lit in (False, True):
            bm = bmesh.new()
            pick = [(q, sw) for q, sw in zip(quads, tint) if (sw in ("coral", "mustard", "mint", "blue")) == lit]
            if not pick:
                bm.free()
                continue
            for q, _sw in pick:
                bm.faces.new([bm.verts.new(p) for p in q])
            o = nk._mesh_object(f"dc_row{i}{lit}", bm)
            for k, (_q, sw) in enumerate(pick):
                nk.set_swatch(o, sw, [k])
            _bind(o, "spin")
            P.append(glow(o) if lit else o)
    return P


def duck():
    Y = "mustard"
    P = [soft("dk_body", [(1.580, 0.120, 0.150, 0, 0.02), (1.615, 0.165, 0.200, 0, 0.02), (1.68, 0.172, 0.208, 0, 0.02), (1.735, 0.135, 0.165, 0, 0.02), (1.765, 0.075, 0.09, 0, 0.0)], "head", Y, power=2.2, verts=24),
         soft("dk_tail", [(1.69, 0.075, 0.06, 0, 0.180), (1.75, 0.045, 0.040, 0, 0.215), (1.79, 0.016, 0.016, 0, 0.240)], "head", Y, verts=12),
         ball("dk_head", 0.115, (0, -0.075, 1.850), "head", Y), soft("dk_bill", [(1.808, 0.036, 0.040, 0, -0.195), (1.822, 0.058, 0.062, 0, -0.195), (1.838, 0.052, 0.050, 0, -0.185), (1.850, 0.026, 0.025, 0, -0.178)], "head", "coral", power=2.2, verts=16)]
    for s, x in LR:
        P += [ball(f"dk_eye{s}", 0.022, (0.048 * x, -0.168, 1.882), "head", "white", (1, 0.5, 1.15)), ball(f"dk_pupil{s}", 0.013, (0.047 * x, -0.178, 1.882), "head", "black", (1, 0.5, 1.15)),
              soft(f"dk_wing{s}", [(1.640, 0.018, 0.070, 0.166 * x, 0.04), (1.675, 0.026, 0.105, 0.172 * x, 0.05), (1.715, 0.022, 0.080, 0.160 * x, 0.075), (1.735, 0.012, 0.035, 0.150 * x, 0.12)], "head", Y, verts=14)]
    return P


def plunger():
    return [ring("pg_cup", [(0.255, 1.500), (0.264, 1.512), (0.260, 1.550), (0.238, 1.600), (0.185, 1.645), (0.110, 1.680), (0.052, 1.698), (0.050, 1.735), (0.030, 1.742)], "head", "red"),
            ring("pg_lip", [(0.255, 1.490), (0.278, 1.498), (0.278, 1.518), (0.262, 1.526)], "head", "red", caps=False),
            cyl("pg_stick", 0.023, 0.38, (0, 0, 1.915), "head", "wood", 14), ball("pg_knob", 0.034, (0, 0, 2.095), "head", "darkwood", (1, 1, 0.9))]


def cake():
    P = [ring("ck_plate", [(0.255, 1.600), (0.262, 1.612), (0.215, 1.618)], "head", "white"), ring("ck_low", [(0.205, 1.614), (0.205, 1.705), (0.195, 1.712)], "head", "cream"),
         ring("ck_ice", [(0.209, 1.690), (0.212, 1.705), (0.200, 1.722), (0.10, 1.724)], "head", "coral"), ring("ck_up", [(0.125, 1.715), (0.125, 1.800), (0.118, 1.806)], "head", "cream"),
         ring("ck_iceB", [(0.129, 1.785), (0.132, 1.800), (0.120, 1.816), (0.05, 1.818)], "head", "coral")]
    for k in range(14):
        a = math.tau * k / 14
        P.append(ball(f"ck_drip{k}", 0.020, (0.203 * math.cos(a), 0.203 * math.sin(a), 1.688 - 0.012 * (k % 3)), "head", "coral", (1, 1, 1.7), None, (6, 4)))
        if k % 2 == 0:
            P.append(ball(f"ck_dot{k}", 0.012, (0.206 * math.cos(a + 0.2), 0.206 * math.sin(a + 0.2), 1.640), "head", ("mint", "mustard", "sky")[k // 2 % 3]))
    for k in range(9):
        a = math.tau * k / 9
        P.append(ball(f"ck_dripB{k}", 0.015, (0.124 * math.cos(a), 0.124 * math.sin(a), 1.782 - 0.010 * (k % 2)), "head", "coral", (1, 1, 1.6), None, (6, 4)))
    for i, (x, y, sw) in enumerate(((-0.062, 0.02, "blue"), (0.0, -0.045, "mint"), (0.062, 0.02, "mustard"))):
        P += [cyl(f"ck_candle{i}", 0.012, 0.095, (x, y, 1.862), "head", sw, 10)] + flame(f"ck_flame{i}", x, y, 1.932)
    P += [ball(f"ck_cherry{i}", 0.022, (0.165 * math.cos(a), 0.165 * math.sin(a), 1.738), "head", "red", (1, 1, 1), None, (6, 5)) for i, a in enumerate((0.6, 2.2, 3.6, 5.2))]
    return P


def shark():
    G = "steel"
    P = [soft("sh_body", [(1.470, 0.262, 0.250, 0, 0.004), (1.53, 0.282, 0.272, 0, 0.004), (1.64, 0.262, 0.262, 0, 0.006), (1.76, 0.205, 0.215, 0, 0.012), (1.88, 0.130, 0.140, 0, 0.022), (1.97, 0.066, 0.072, 0, 0.034), (2.02, 0.038, 0.040, 0, 0.040)], "head", G, power=2.2, verts=28),
         soft("sh_gum", [(1.452, 0.246, 0.234, 0, 0.004), (1.474, 0.258, 0.246, 0, 0.004), (1.480, 0.240, 0.230, 0, 0.004)], "head", "coral", power=2.2, verts=28)]
    nk.paint(P[0], "white", lambda c, n: c.y > 0.09 and c.z < 1.92)  # its belly faces backwards
    for k in range(22):
        a = math.tau * (k + 0.5) / 22
        P.append(_bind(nk.cone(f"sh_tooth{k}", 0.026, 0.002, 0.050, (0.247 * math.cos(a), 0.004 + 0.235 * math.sin(a), 1.414), 6, "white", (math.pi, 0, 0)), "head"))
    for s, x in LR:
        P += [ball(f"sh_eye{s}", 0.026, (0.212 * x, -0.165, 1.600), "head", "white", (0.8, 0.8, 1)), ball(f"sh_pupil{s}", 0.016, (0.222 * x, -0.180, 1.598), "head", "black"),
              _bind(nk.extrude(f"sh_fin{s}", [(0.215 * x, 1.665), (0.385 * x, 1.720), (0.400 * x, 1.760), (0.185 * x, 1.775)][::x], 0.030, (0, 0.03, 0), G), "head"),
              _bind(nk.extrude(f"sh_tail{s}", [(0.0, 1.985), (0.060 * x, 2.010), (0.175 * x, 2.095), (0.160 * x, 2.120), (0.0, 2.060)][::x], 0.028, (0, 0.042, 0), G), "head")]
        P += [part(f"sh_gill{s}{i}", (0.008, 0.050, 0.008), ((0.262 - 0.020 * i) * x, -0.02, 1.655 + 0.030 * i), "head", "charcoal", 0.002) for i in range(3)]
    P.append(_bind(nk.extrude("sh_dorsal", [(-0.225, 1.70), (-0.330, 1.830), (-0.300, 1.850), (-0.140, 1.860)], 0.030, (0, 0, 0), G, axis="X"), "head"))
    return P


def cactus():
    P = [ring("cc_pot", [(0.115, 1.590), (0.150, 1.720), (0.142, 1.722)], "head", "coral"), ring("cc_rim", [(0.150, 1.700), (0.168, 1.704), (0.170, 1.735), (0.150, 1.742), (0.140, 1.728)], "head", "coral"),
         cyl("cc_soil", 0.142, 0.012, (0, 0, 1.728), "head", "darkwood", 20)]
    trunk = soft("cc_trunk", [(1.72, 0.066, 0.066), (1.78, 0.078, 0.078), (1.92, 0.078, 0.078), (1.99, 0.060, 0.060), (2.015, 0.025, 0.025)], "head", "plant", power=2.0, verts=32)
    for v in trunk.data.vertices:
        k = 1 + 0.045 * math.cos(8 * math.atan2(v.co.y, v.co.x))
        v.co.x, v.co.y = v.co.x * k, v.co.y * k
    P.append(trunk)
    for s, x, z in (("L", 1, 1.845), ("R", -1, 1.80)):
        P += [soft(f"cc_arm{s}", [(z - 0.02, 0.028, 0.030, 0.128 * x, 0), (z, 0.036, 0.036, 0.132 * x, 0), (z + 0.07, 0.034, 0.034, 0.138 * x, 0), (z + 0.10, 0.016, 0.016, 0.138 * x, 0)], "head", "plant", verts=14),
              ball(f"cc_elbow{s}", 0.032, (0.095 * x, 0, z), "head", "plant", (1.5, 0.95, 0.95))]
    P += [part(f"cc_spike{i}", (0.004, 0.018, 0.004), (0.052 * math.sin(i * 1.9), -0.080, 1.775 + 0.024 * i), "head", "white", 0.001) for i in range(9)]
    P += [ball(f"cc_petal{k}", 0.018, (0.030 + 0.022 * math.cos(k * 1.2566), -0.012 + 0.022 * math.sin(k * 1.2566), 2.022), "head", "coral", (1, 1, 0.7)) for k in range(5)] + [ball("cc_eye", 0.012, (0.030, -0.012, 2.032), "head", "mustard")]
    return P


def siren():
    P = [ring("sr_foot", [(0.135, 1.588), (0.150, 1.596), (0.150, 1.625), (0.120, 1.640)], "head", "steel"), ring("sr_rubber", [(0.156, 1.580), (0.162, 1.588), (0.154, 1.600)], "head", "black", caps=False)]
    dome = ring("sr_dome", [(0.112, 1.632), (0.114, 1.700), (0.104, 1.745), (0.070, 1.782), (0.025, 1.796)], "spin", "blue", 28)
    nk.paint(dome, "red", lambda c, n: c.x < 0)
    P += [glow(dome), part("sr_seam", (0.010, 0.240, 0.010), (0, 0, 1.690), "spin", "charcoal", 0.002), part("sr_lamp", (0.03, 0.03, 0.05), (0, 0, 1.80), "spin", "steel", 0.006),
          _bind(nk.torus("sr_strap", 0.222, 0.010, (0, 0.01, 1.375), "black", R90X, (8, 172), 20, 6), "head")]
    return P


def saucer():
    P = [ring("uf_hull", [(0.075, 1.735), (0.150, 1.745), (0.330, 1.800), (0.345, 1.815), (0.330, 1.830), (0.170, 1.868), (0.13, 1.872)], "spin", "steel", 40),
         ring("uf_belt", [(0.342, 1.806), (0.354, 1.815), (0.342, 1.824)], "spin", "gold", 40, False), glow(cyl("uf_eye", 0.070, 0.012, (0, 0, 1.732), "head", "mint", 20)),
         soft("uf_pilot", [(1.862, 0.035, 0.030), (1.900, 0.050, 0.042), (1.945, 0.066, 0.055), (1.975, 0.050, 0.042), (1.988, 0.02, 0.02)], "head", "plant", verts=16, power=2.2),
         _bind(nk.torus("uf_dome", 0.122, 0.008, (0, 0, 1.872), "sky", verts=28), "spin")]
    P += [ball(f"uf_eye{s}", 0.017, (0.026 * x, -0.050, 1.945), "head", "black", (1.0, 0.5, 1.3)) for s, x in LR]
    P += [_bind(nk.torus(f"uf_rib{k}", 0.126, 0.0055, (0, 0, 1.872), "sky", (math.radians(90), 0, math.radians(60 * k)), (0, 180), 16, 6), "spin") for k in range(3)]
    P += [glow(ball(f"uf_lamp{k}", 0.024, (0.250 * math.cos(math.tau * k / 8), 0.250 * math.sin(math.tau * k / 8), 1.852), "spin", ("coral", "mustard", "mint", "sky")[k % 4], (1, 1, 0.7), None, (6, 5))) for k in range(8)]
    P += [glow(ball(f"uf_low{k}", 0.018, (0.235 * math.cos(math.tau * k / 6), 0.235 * math.sin(math.tau * k / 6), 1.772), "spin", "mustard", (1, 1, 0.7))) for k in range(6)]
    return P + [cyl(f"uf_mast{k}", 0.006, 0.14, (0.10 * math.cos(math.tau * k / 3), 0.10 * math.sin(math.tau * k / 3), 1.665), "head", "steel", 6) for k in range(3)]


def build(rig):
    made = {"Cat": cat, "Cone": cone, "Pumpkin": pumpkin, "Santa": santa, "Disco": disco, "Duck": duck, "Plunger": plunger, "Cake": cake, "Shark": shark, "Cactus": cactus, "Siren": siren, "Saucer": saucer}
    assert list(made) == list(PLAN), "every hat needs a plan"
    return [cb.finish(f"COS_Hat_{n}", f(), rig) for n, f in made.items()]
