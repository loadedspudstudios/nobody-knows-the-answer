"""B03 Paper evidence bag: kraft bag with a folded top and a barcode label. 0.26 x 0.16 x 0.34 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("eb_bag", (0.26, 0.16, 0.28), swatch="khaki", bevel=0.01),
         nk.box("eb_fold", (0.26, 0.1, 0.06), loc=(0, 0.02, 0.28), swatch="khaki", bevel=0.01),
         nk.box("eb_label", (0.18, 0.005, 0.07), loc=(0, -0.081, 0.06), swatch="offwhite")]
    for i in range(7):
        p.append(nk.box(f"eb_bar{i}", (0.008 if i % 2 else 0.014, 0.004, 0.04), loc=(-0.06 + i * 0.02, -0.085, 0.075), swatch="black"))
    p.append(nk.box("eb_word", (0.18, 0.004, 0.03), loc=(0, -0.083, 0.18), swatch="black"))
    return nk.finish("PROP_EvidenceBag", p)
