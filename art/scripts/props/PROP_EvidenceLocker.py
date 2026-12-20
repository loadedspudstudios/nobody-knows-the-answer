"""B03 Evidence locker carcass: tall steel cabinet with two fixed door leaves (left, centre) and an open bay on the right
for PROP_LockerDoor (which carries the keypad) and a header sign board. Front -Y. 1.5 x 0.55 x 2.05 m."""
import nkta_helpers as nk
def build():
    w, d, h = 1.5, 0.55, 2.05
    p = [nk.box("el_back", (w, 0.04, h), loc=(0, 0.255, 0), swatch="steel"),
         nk.box("el_top", (w + 0.04, d + 0.02, 0.05), loc=(0, 0, h - 0.05), swatch="steel", bevel=0.01),
         nk.box("el_plinth", (w, d, 0.08), swatch="charcoal"),
         nk.box("el_sign", (w - 0.1, 0.03, 0.22), loc=(0, -0.29, h - 0.32), swatch="offwhite"),
         nk.box("el_shelf", (0.46, 0.5, 0.02), loc=(0.5, 0, 0.95), swatch="steel")]
    for s in (-1, 1):
        p.append(nk.box(f"el_side{s}", (0.03, d, h - 0.05), loc=(s * (w / 2 - 0.015), 0, 0), swatch="steel"))
    for i, x in enumerate((-0.5, 0.0)):
        p.append(nk.box(f"el_door{i}", (0.48, 0.03, 1.82), loc=(x, -0.26, 0.1), swatch="steel", bevel=0.006))
        p.append(nk.box(f"el_handle{i}", (0.02, 0.03, 0.22), loc=(x + 0.18, -0.29, 0.9), swatch="charcoal"))
        for v in range(3):
            p.append(nk.box(f"el_vent{i}{v}", (0.26, 0.01, 0.02), loc=(x, -0.28, 1.6 + v * 0.05), swatch="charcoal"))
            p.append(nk.box(f"el_ventb{i}{v}", (0.26, 0.01, 0.02), loc=(x, -0.28, 0.25 + v * 0.05), swatch="charcoal"))
    return nk.finish("PROP_EvidenceLocker", p)
