"""Paints every texture of the 3D look (docs/08_Art_Style.md) with numpy, in about 20 seconds:

    python3 tools/make_textures.py

  assets/textures/atlas.png       8 x 4 painted tiles, one per palette swatch: wood grain, brushed metal, cloth, leaf...
                                  Every model's UVs point into these tiles (art/scripts/nkta_helpers.py, unwrap()).
  assets/textures/surf_*.png      seamless room surfaces: planks, plaster, panelling, ceiling, cork, checker vinyl
  assets/textures/poster_nobody.png  the NOBODY AGENCY poster

Colours come from src/office/palette.gd and the tile order from Toon.SWATCHES, so to retune a colour: edit the palette,
run this, done. The models don't need rebuilding."""
import os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "textures")
COLS, ROWS, TILE = 8, 4, 256


def palette():
    gd = open(os.path.join(ROOT, "src/office/palette.gd")).read()
    col = {k: tuple(float(x) for x in v.split(",")[:3]) for k, v in re.findall(r'"(\w+)": Color\(([^)]*)\)', gd)}
    for const, names in (("SKIN", ("skin_light", "skin_mid", "skin_dark")), ("HAIR", ("hair_dark", "hair_brown", "hair_ginger"))):
        row = re.search(const + r": Array\[Color\] = \[(.*?)\]\n", gd).group(1)
        for n, v in zip(names, re.findall(r"Color\(([^)]*)\)", row)):
            col[n] = tuple(float(x) for x in v.split(","))
    order = re.search(r"const SWATCHES: Array\[String\] = \[(.*?)\]", open(os.path.join(ROOT, "src/render/toon.gd")).read(), re.S).group(1)
    return col, re.findall(r'"(\w+)"', order)


def noise(h, w, fx, fy, seed):
    """Seamless noise, -1 to 1. fx and fy are the blob counts across the image (low = long streaks)."""
    r = np.random.default_rng(seed).normal(size=(h, w))
    ky, kx = np.fft.fftfreq(h) * h, np.fft.rfftfreq(w) * w
    f = np.fft.rfft2(r) * np.exp(-(kx[None, :] / fx) ** 2 - (ky[:, None] / fy) ** 2)
    n = np.fft.irfft2(f, s=(h, w))
    return n / (np.abs(n).max() + 1e-9)


def tint(base, shade, warm=0.35):
    """base colour times (1 + shade). Shadows drift warm and highlights drift yellow, like a painted texture."""
    b = np.array(base)[None, None, :]
    s = shade[..., None]
    drift = np.array([0.0, -0.10, -0.22])[None, None, :] * np.clip(-s, 0, 1) * warm * 3
    return np.clip(b * (1 + s) + b * drift, 0, 1)


def save(name, a):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, name), optimize=True)


def grain(h, w, seed, strength=1.0):
    """Wood: long streaks along x with a few darker lines and a wobble."""
    streak = noise(h, w, 3, 40, seed) * 0.10 + noise(h, w, 2, 90, seed + 1) * 0.07
    yy = np.linspace(0, 1, h, endpoint=False)[:, None] + noise(h, w, 3, 3, seed + 2) * 0.035
    rings = 0.5 + 0.5 * np.sin(yy * 2 * np.pi * 9)
    lines = -np.clip(rings - 0.86, 0, 1) * 0.75
    return (streak + lines + noise(h, w, 3, 4, seed + 3) * 0.06) * strength


KIND = {"wood": "wood", "darkwood": "wood", "steel": "metal", "slate": "metal", "white": "metal", "navy": "metal", "gold": "metal",
        "charcoal": "plastic", "black": "plastic", "carpet": "cloth", "khaki": "cloth", "plant": "leaf",
        "hair_dark": "hair", "hair_brown": "hair", "hair_ginger": "hair", "sky": "glass"}


def tile(kind, seed):
    n = TILE
    blotch = noise(n, n, 4, 4, seed) * 0.055 + noise(n, n, 14, 14, seed + 1) * 0.03
    if kind == "wood":
        return grain(n, n, seed)
    if kind == "metal":
        return blotch * 0.8 + noise(n, n, 4, 110, seed + 2) * 0.03
    if kind == "cloth":
        y, x = np.mgrid[0:n, 0:n]
        return blotch + np.sin(x * np.pi / 2) * np.sin(y * np.pi / 2) * 0.03 + noise(n, n, 60, 60, seed + 3) * 0.04
    if kind == "leaf":
        y, x = np.mgrid[0:n, 0:n] / n
        return blotch * 1.6 + np.abs(np.sin((x + np.abs(y - 0.5)) * np.pi * 12)) ** 8 * 0.05
    if kind == "hair":
        return blotch + noise(n, n, 4, 50, seed + 2) * 0.16
    return blotch * (0.7 if kind == "glass" else 1.0)


def atlas(col, order):
    a = np.zeros((ROWS * TILE, COLS * TILE, 3))
    for i in range(COLS * ROWS):
        name = order[i] if i < len(order) else order[0]
        r, c = divmod(i, COLS)
        a[r * TILE:(r + 1) * TILE, c * TILE:(c + 1) * TILE] = tint(col[name], tile(KIND.get(name, "paint"), 100 + i * 7))
    save("atlas.png", a)


def planks(col):
    """Warm office boards, 2 m across: eight rows with staggered joints. Boards run along x."""
    n, rows = 1024, 8
    a = np.zeros((n, n, 3))
    rng = np.random.default_rng(5)
    rh = n // rows
    for r in range(rows):
        cuts = sorted(((r * 0.37) % 1 + k * 0.5) % 1 for k in range(2))
        g = grain(rh, n, 300 + r * 9, 0.42)
        shade = np.zeros((rh, n))
        for k in range(2):
            x0, x1 = int(cuts[k] * n), int(cuts[(k + 1) % 2] * n)
            idx = np.arange(x0, x1 if x1 > x0 else x1 + n) % n
            shade[:, idx] = rng.uniform(-0.055, 0.045)
        s = g + shade
        s[:3, :] -= 0.17
        s[3:6, :] += 0.07
        for x in cuts:
            i = int(x * n)
            s[:, i:i + 3] -= 0.16
        a[r * rh:(r + 1) * rh] = tint(col["carpet"], s)
    save("surf_planks.png", a)


def surfaces(col):
    n = 512
    planks(col)
    plaster = noise(n, n, 5, 5, 1) * 0.045 + noise(n, n, 26, 26, 2) * 0.022 + noise(n, n, 120, 120, 3) * 0.018
    for name, key in (("plaster", "wall"), ("roomwall", "roomwall")):
        save(f"surf_{name}.png", tint(col[key], plaster))
    # Tongue-and-groove panelling: 4 boards per metre, grain running up.
    p = np.concatenate([grain(n // 4, n, 40 + i, 0.35) + np.random.default_rng(i).uniform(-0.03, 0.03) for i in range(4)], 0)
    edge = np.arange(n) % (n // 4)
    p += np.where(edge < 3, -0.24, np.where(edge < 6, 0.08, 0.0))[:, None]
    save("surf_panel.png", tint(col["wainscot"], np.rot90(p)))
    # Ceiling: big painted boards.
    c = noise(n, n, 4, 60, 8) * 0.05 + noise(n, n, 5, 5, 9) * 0.05
    c += np.where(np.arange(n) % (n // 4) < 4, -0.22, 0.0)[:, None]
    save("surf_ceiling.png", tint(col["ceiling"], c))
    cork = noise(n, n, 60, 60, 11) * 0.10 + noise(n, n, 150, 150, 12) * 0.12 + noise(n, n, 5, 5, 13) * 0.05
    cork -= (noise(n, n, 80, 80, 14) > 0.42) * 0.16
    save("surf_cork.png", tint(col["cork"], cork))
    for name, a, b in (("vinyl", (0.74, 0.60, 0.48), (0.58, 0.45, 0.36)), ("tile", (0.88, 0.78, 0.62), (0.56, 0.70, 0.58))):
        y, x = np.mgrid[0:n, 0:n] // (n // 2)
        s = noise(n, n, 6, 6, 21) * 0.05 + noise(n, n, 40, 8, 22) * 0.035
        g = np.minimum(np.arange(n) % (n // 2), (n // 2 - 1) - np.arange(n) % (n // 2))
        bevel = lambda d: np.where(d < 2, -0.20, np.where(d < 6, 0.05, 0.0))
        s = s + np.minimum(bevel(g)[:, None], bevel(g)[None, :])
        save(f"surf_{name}.png", np.where(((x + y) % 2 == 0)[..., None], tint(a, s), tint(b, s)))


def poster(col):
    w, h = 512, 660
    k = 3
    im = Image.new("RGB", (w * k, h * k), tuple(int(255 * v) for v in (0.93, 0.83, 0.68)))
    d = ImageDraw.Draw(im)
    ink = (62, 46, 40)
    S = lambda *p: [(x * k, y * k) for x, y in p]
    # the fedora
    d.ellipse([66 * k, 218 * k, 446 * k, 300 * k], fill=ink)
    d.polygon(S((140, 262), (150, 160), (176, 112), (222, 104), (256, 122), (290, 104), (336, 112), (362, 160), (372, 262)), fill=ink)
    d.polygon(S((139, 236), (142, 204), (370, 204), (373, 236)), fill=(158, 62, 44))
    f = ImageFont.truetype(os.path.join(ROOT, "assets/ui/fonts/AsapCondensed-Bold.ttf"), 138 * k)
    for t, y in (("NOBODY", 400), ("AGENCY", 524)):
        d.text((256 * k, y * k), t, font=f, fill=ink, anchor="mm")
    im = im.resize((w, h), Image.LANCZOS)
    a = np.asarray(im) / 255.0
    s = noise(h, w, 5, 5, 31) * 0.06 + noise(h, w, 90, 90, 32) * 0.04
    save("poster_nobody.png", a * (1 + s[..., None]))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    colours, names = palette()
    atlas(colours, names)
    surfaces(colours)
    poster(colours)
    for f in sorted(os.listdir(OUT)):
        if f.endswith(".png"):
            print(f, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")
