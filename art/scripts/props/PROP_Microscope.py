"""B02 Lab microscope, rebuilt with model pipeline v2 (docs/06_Model_Pipeline.md) from the 'Text to 3D' reference:
a modern low-poly compound microscope. Faces -Y (stage side); the eyepiece leans back over the arm."""
import math
import nkta_helpers as nk

# Step 2: the model plan, written before any geometry; validate() checks the model against it.
PLAN = {
    "name": "PROP_Microscope",
    "brief": "A modern microscope, low poly style. Forensics Lab bench prop, seen from 0.6 to 3 m.",
    "category": "prop",
    "dims_m": (0.21, 0.29, 0.49),   # x, y, z: fits on PROP_LabBench next to PROP_DNAAnalyser
    "tris": (300, 1200),             # small hero prop: more than a mug, far less than a character
    "swatches": ["white", "black", "steel", "sky"],
    "silhouette": "C-shaped arm at the back, square black stage in front, one tilted eyepiece on top",
    "parts": {
        "primary": "rounded base, C arm (extruded side profile), head, stage, nosepiece, eyepiece tube, focus knob",
        "secondary": "black foot plate, lit illuminator, condenser, slide + 2 clips, 3 objectives, "
                     "two-step focus knobs on both sides, eyepiece cup, black trim under the head",
    },
    "materials": "white body, black rubbery parts, steel clips and lens barrels, sky glass on the slide and lamp",
    "collision": "box (the bench owns collision; the prop is decor)",
}

EYE_TILT = -0.6  # radians about X: leans the eyepiece back toward +Y (over the arm)
EYE_DIR = (0, math.sin(-EYE_TILT), math.cos(EYE_TILT))


def _arm():
    # side profile in the YZ plane (y, z), counter-clockwise: back column curving forward into the head
    outline = [(0.03, 0.045), (0.125, 0.045), (0.132, 0.17), (0.125, 0.28), (0.1, 0.35), (0.055, 0.395),
               (-0.02, 0.405), (-0.02, 0.35), (0.035, 0.34), (0.065, 0.3), (0.075, 0.22), (0.06, 0.12)]
    return nk.extrude("ms_arm", outline, 0.06, axis="X", swatch="white", bevel=0.006)


def blockout():
    """Step 3: primary shapes only. Proportions and silhouette are judged on this clay render."""
    return [
        nk.rbox("ms_base", (0.2, 0.28, 0.035), loc=(0, 0, 0.012), swatch="white", radius=0.018, segments=1),
        _arm(),
        nk.rbox("ms_head", (0.085, 0.15, 0.07), loc=(0, -0.015, 0.34), swatch="white", radius=0.02),
        nk.rbox("ms_stage", (0.15, 0.13, 0.016), loc=(0, -0.05, 0.17), swatch="black", radius=0.006, segments=1),
        nk.box("ms_bracket", (0.05, 0.08, 0.03), loc=(0, 0.03, 0.155), swatch="white"),
        nk.lathe("ms_turret", [(0, 0), (0.036, 0), (0.03, 0.03), (0, 0.03)], loc=(0, -0.05, 0.345),
                 verts=10, swatch="black", rot=(math.pi, 0, 0)),
        nk.lathe("ms_tube", [(0.018, 0), (0.018, 0.065), (0, 0.065)], loc=(0, -0.02, 0.385),
                 verts=10, swatch="white", rot=(EYE_TILT, 0, 0)),
        nk.lathe("ms_knob", [(0, 0), (0.03, 0), (0.033, 0.006), (0.033, 0.02), (0.029, 0.026), (0, 0.026)],
                 loc=(0.03, 0.09, 0.16), verts=10, swatch="black", rot=(0, math.pi / 2, 0)),
    ]


def detail(parts):
    """Step 4: secondary shapes, accents and colour breakup on top of the blockout."""
    head = parts[2]
    nk.paint(head, "black", lambda c, n: n.z < -0.9)  # dark trim under the head, like the reference
    knob = parts[-1]
    fine = nk.lathe("ms_fine", [(0.016, 0), (0.016, 0.016), (0.012, 0.02), (0, 0.02)],
                    loc=(0.056, 0.09, 0.16), verts=8, swatch="steel", rot=(0, math.pi / 2, 0))
    eye_top = [0.0, -0.02 + EYE_DIR[1] * 0.06, 0.385 + EYE_DIR[2] * 0.06]
    parts += [
        nk.rbox("ms_foot", (0.21, 0.29, 0.014), swatch="black", radius=0.012, segments=1),
        nk.lathe("ms_lamp", [(0.032, 0), (0.03, 0.02), (0.018, 0.03), (0, 0.032)], loc=(0, -0.05, 0.047),
                 verts=10, swatch="black"),
        nk.cylinder("ms_lamp_glass", 0.016, 0.004, loc=(0, -0.05, 0.075), verts=10, swatch="sky"),
        nk.lathe("ms_condenser", [(0.022, 0), (0.022, 0.02), (0.016, 0.03), (0, 0.03)], loc=(0, -0.05, 0.14),
                 verts=10, swatch="black"),
        nk.box("ms_slide", (0.075, 0.028, 0.003), loc=(0, -0.05, 0.186), swatch="sky"),
        nk.lathe("ms_cup", [(0.021, 0), (0.021, 0.035), (0.024, 0.04), (0.024, 0.05), (0, 0.05)],
                 loc=tuple(eye_top), verts=10, swatch="black", rot=(EYE_TILT, 0, 0)),
        fine, nk.mirror_x(knob), nk.mirror_x(fine),
    ]
    for x in (-0.042, 0.042):
        parts += [nk.box(f"ms_clip{x}", (0.012, 0.055, 0.004), loc=(x, -0.06, 0.186), swatch="steel"),
                  nk.cylinder(f"ms_clippin{x}", 0.006, 0.008, loc=(x, -0.03, 0.186), verts=6, swatch="steel")]
    objective = [(0, 0), (0.012, 0), (0.012, 0.04), (0.009, 0.06), (0, 0.06)]
    for tilt, x in ((0, 0.0), (0.55, 0.015), (-0.55, -0.015)):
        parts.append(nk.lathe(f"ms_obj{tilt}", objective, loc=(x, -0.05, 0.318), verts=8,
                              swatch="steel" if tilt == 0 else "black", rot=(math.pi, tilt, 0)))
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
