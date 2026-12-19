"""B13 Cardboard archive box with a lid lip, hand hole and a label card on the front. Faces -Y. 0.4 x 0.3 x 0.28 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("ab_box", (0.4, 0.3, 0.26), swatch="khaki", bevel=0.006),
         nk.box("ab_lid", (0.41, 0.31, 0.04), loc=(0, 0, 0.24), swatch="khaki", bevel=0.004),
         nk.box("ab_label", (0.18, 0.01, 0.1), loc=(0, -0.152, 0.08), swatch="offwhite"),
         nk.box("ab_hole", (0.1, 0.01, 0.025), loc=(0, -0.152, 0.2), swatch="darkwood")]
    return nk.finish("PROP_ArchiveBox", p)
