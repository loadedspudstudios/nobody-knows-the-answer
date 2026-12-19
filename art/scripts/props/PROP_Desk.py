"""A05 Role desk: wood top, drawer pedestal on the right, modesty panel at the back (+Y), legs on the left.
The role colour accent strip is added in Godot. 1.6 x 0.8 x 0.78 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("dk_top", (1.6, 0.8, 0.05), loc=(0, 0, 0.73), swatch="wood", bevel=0.015),
         nk.box("dk_ped", (0.46, 0.68, 0.73), loc=(0.52, 0.02, 0), swatch="darkwood", bevel=0.01),
         nk.box("dk_panel", (1.4, 0.03, 0.45), loc=(0, 0.36, 0.28), swatch="darkwood")]
    for i, z in enumerate((0.5, 0.27, 0.04)):
        p.append(nk.box(f"dk_drawer{i}", (0.4, 0.02, 0.2), loc=(0.52, -0.33, z), swatch="wood", bevel=0.005))
        p.append(nk.box(f"dk_knob{i}", (0.1, 0.025, 0.02), loc=(0.52, -0.35, z + 0.14), swatch="gold"))
    for x in (-0.74,):
        for y in (-0.32, 0.32):
            p.append(nk.box(f"dk_leg{y}", (0.06, 0.06, 0.73), loc=(x, y, 0), swatch="darkwood"))
    return nk.finish("PROP_Desk", p)
