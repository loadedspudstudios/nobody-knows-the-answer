"""P28-09 Desk item: the mini zen garden. Rake it until the case goes away. Faces -Y."""
import math
import nkta_helpers as nk

PLAN = {
    "name": "PROP_ToyZen",
    "brief": "A dark wooden tray of raked sand with three stones, a tiny red bridge and a little rake.",
    "category": "prop",
    "dims_m": (0.17, 0.12, 0.055),
    "tris": (120, 500),
    "swatches": ["darkwood", "cream", "slate", "red", "wood", "plant", "khaki"],
    "silhouette": "a low tray with stones and a bridge",
    "parts": {
        "primary": "tray, sand, stones",
        "secondary": "raked lines, bridge, moss, rake",
    },
    "materials": "dark tray, pale sand, grey stones, red bridge",
    "collision": "box (DeskToy)",
}

def blockout():
    return [
        nk.rbox("tz_tray", (0.17, 0.12, 0.024), swatch="darkwood", radius=0.005),
        nk.box("tz_sand", (0.152, 0.102, 0.004), loc=(0, 0, 0.0225), swatch="cream"),
        nk.sphere("tz_stone1", 0.022, loc=(-0.042, 0.018, 0.034), swatch="slate", segments=10, rings=7, scale=(1, 0.85, 0.95)),
        nk.sphere("tz_stone2", 0.013, loc=(-0.018, 0.030, 0.030), swatch="slate", segments=10, rings=7, scale=(1.1, 0.9, 0.8)),
        nk.sphere("tz_stone3", 0.009, loc=(-0.056, -0.010, 0.029), swatch="slate", segments=8, rings=6),
    ]


def detail(parts):
    for i in range(5):  # raked lines
        parts.append(nk.box(f"tz_line{i}", (0.144, 0.003, 0.0025), loc=(0, -0.044 + i * 0.0085, 0.0262), swatch="khaki"))
    arch = [(0.028 * math.cos(math.radians(a)) + 0.040, 0.026 * math.sin(math.radians(a)) + 0.024) for a in range(0, 181, 30)]
    inner = [(0.019 * math.cos(math.radians(a)) + 0.040, 0.017 * math.sin(math.radians(a)) + 0.024) for a in range(180, -1, -30)]
    parts += [
        nk.extrude("tz_bridge", arch + inner, 0.022, loc=(0, 0.020, 0), swatch="red"),
        nk.sphere("tz_moss", 0.014, loc=(-0.045, 0.030, 0.029), swatch="plant", segments=8, rings=5, scale=(1.4, 0.8, 0.6)),
        nk.box("tz_rake", (0.075, 0.005, 0.005), loc=(0.022, -0.030, 0.0285), swatch="wood"),
        nk.box("tz_rakehead", (0.005, 0.026, 0.006), loc=(-0.017, -0.030, 0.028), swatch="wood"),
    ]
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
