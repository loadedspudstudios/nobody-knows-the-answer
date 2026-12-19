"""B14 Low dark-wood credenza under the board's west end: two doors, a drawer row, steel pulls. 1.4 x 0.45 x 0.8 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("cr_body", (1.4, 0.45, 0.72), loc=(0, 0, 0.04), swatch="darkwood", bevel=0.015),
         nk.box("cr_top", (1.46, 0.5, 0.04), loc=(0, 0, 0.8 - 0.04), swatch="wood"),
         nk.box("cr_kick", (1.32, 0.4, 0.04), loc=(0, 0.01, 0), swatch="black")]
    for i, x in enumerate((-0.35, 0.35)):
        p += [nk.box(f"cr_door{i}", (0.64, 0.02, 0.44), loc=(x, -0.23, 0.08), swatch="wood", bevel=0.006),
              nk.box(f"cr_pull{i}", (0.02, 0.03, 0.14), loc=(x + (0.27 if i == 0 else -0.27), -0.25, 0.28), swatch="steel"),
              nk.box(f"cr_drawer{i}", (0.64, 0.02, 0.16), loc=(x, -0.23, 0.55), swatch="wood", bevel=0.006),
              nk.box(f"cr_dpull{i}", (0.16, 0.03, 0.02), loc=(x, -0.25, 0.62), swatch="steel")]
    return nk.finish("PROP_Credenza", p)
