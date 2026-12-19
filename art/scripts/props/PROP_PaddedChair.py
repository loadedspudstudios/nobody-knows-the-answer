"""B01 Padded metal interrogation chair: tube frame, slate seat and back pads. Faces -Y. 0.48 x 0.5 x 0.88 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("pc_seat", (0.46, 0.44, 0.07), loc=(0, 0, 0.42), swatch="slate", bevel=0.015),
         nk.box("pc_back", (0.44, 0.07, 0.32), loc=(0, 0.21, 0.54), swatch="slate", bevel=0.015),
         nk.box("pc_seatpan", (0.42, 0.40, 0.02), loc=(0, 0, 0.40), swatch="charcoal")]
    for x in (-0.2, 0.2):
        for y in (-0.18, 0.18):
            p.append(nk.box(f"pc_leg{x}{y}", (0.03, 0.03, 0.40), loc=(x, y, 0), swatch="steel"))
        p.append(nk.box(f"pc_upright{x}", (0.03, 0.03, 0.48), loc=(x, 0.23, 0.40), swatch="steel"))
        p.append(nk.box(f"pc_rail{x}", (0.03, 0.40, 0.025), loc=(x, 0, 0.12), swatch="steel"))
    return nk.finish("PROP_PaddedChair", p)
