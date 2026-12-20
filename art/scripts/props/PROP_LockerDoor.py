"""B03 Evidence locker's keypad door (swings open in game). Hinge on its left edge at the origin, leaf runs +X. Front -Y.
Carries the keypad. 0.48 x 0.06 x 1.82 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("ld_leaf", (0.48, 0.03, 1.82), loc=(0.24, 0, 0), swatch="steel", bevel=0.006),
         nk.box("ld_handle", (0.02, 0.03, 0.22), loc=(0.43, -0.03, 0.8), swatch="charcoal"),
         nk.box("ld_keypad", (0.1, 0.03, 0.16), loc=(0.28, -0.03, 0.85), swatch="black", bevel=0.005),
         nk.box("ld_keyled", (0.04, 0.01, 0.012), loc=(0.28, -0.046, 0.98), swatch="mint")]
    for r in range(4):
        for c in range(3):
            p.append(nk.box(f"ld_k{r}{c}", (0.018, 0.008, 0.018), loc=(0.255 + c * 0.025, -0.048, 0.865 + r * 0.025), swatch="steel"))
    for v in range(3):
        p.append(nk.box(f"ld_vent{v}", (0.26, 0.01, 0.02), loc=(0.24, -0.02, 1.5 + v * 0.05), swatch="charcoal"))
        p.append(nk.box(f"ld_ventb{v}", (0.26, 0.01, 0.02), loc=(0.24, -0.02, 0.15 + v * 0.05), swatch="charcoal"))
    return nk.finish("PROP_LockerDoor", p)
