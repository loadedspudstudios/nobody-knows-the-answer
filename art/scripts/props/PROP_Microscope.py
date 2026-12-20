"""B02 Lab microscope: white body, black eyepieces and objective turret, stage with a glowing slide. Faces -Y. 0.22 x 0.3 x 0.42 m."""
import math
import nkta_helpers as nk
def build():
    p = [nk.box("ms_base", (0.2, 0.26, 0.04), loc=(0, 0.01, 0), swatch="white", bevel=0.01),
         nk.box("ms_arm", (0.07, 0.08, 0.3), loc=(0, 0.09, 0.04), swatch="white", bevel=0.012),
         nk.box("ms_head", (0.09, 0.16, 0.07), loc=(0, 0.03, 0.29), swatch="white", bevel=0.012),
         nk.box("ms_stage", (0.14, 0.12, 0.015), loc=(0, -0.03, 0.15), swatch="black"),
         nk.box("ms_slide", (0.07, 0.025, 0.004), loc=(0, -0.03, 0.165), swatch="sky"),
         nk.cylinder("ms_turret", 0.03, 0.04, loc=(0, -0.03, 0.22), verts=8, swatch="black"),
         nk.cylinder("ms_obj", 0.01, 0.04, loc=(0, -0.03, 0.18), verts=6, swatch="steel"),
         nk.cylinder("ms_knob", 0.025, 0.11, loc=(-0.055, 0.09, 0.12), verts=8, swatch="black", rot=(0, math.pi / 2, 0))]
    for x in (-0.02, 0.02):
        p.append(nk.cylinder(f"ms_eye{x}", 0.012, 0.08, loc=(x, 0.06, 0.34), verts=8, swatch="black", rot=(-0.6, 0, 0)))
    return nk.finish("PROP_Microscope", p)
