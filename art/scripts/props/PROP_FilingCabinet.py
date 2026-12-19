"""A14 Filing cabinet: blue-grey metal, 4 drawers with handles and label slots. 0.5 x 0.6 x 1.3 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("fc_body", (0.5, 0.6, 1.3), swatch="steel", bevel=0.015)]
    for i in range(4):
        z = 0.05 + i * 0.31
        p += [nk.box(f"fc_dr{i}", (0.44, 0.02, 0.28), loc=(0, -0.305, z), swatch="steel", bevel=0.006),
              nk.box(f"fc_h{i}", (0.16, 0.03, 0.025), loc=(0, -0.325, z + 0.13), swatch="charcoal"),
              nk.box(f"fc_lbl{i}", (0.1, 0.012, 0.045), loc=(0, -0.318, z + 0.19), swatch="cream")]
    return nk.finish("PROP_FilingCabinet", p)
