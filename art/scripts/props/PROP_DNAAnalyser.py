"""B02 DNA analyser: chunky white box, small screen, glowing blue slot. Faces -Y. 0.5 x 0.45 x 0.55 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("dn_body", (0.5, 0.45, 0.5), loc=(0, 0, 0), swatch="white", bevel=0.02),
         nk.box("dn_top", (0.46, 0.4, 0.05), loc=(0, 0.01, 0.5), swatch="offwhite", bevel=0.01),
         nk.box("dn_panel", (0.3, 0.02, 0.24), loc=(0, -0.22, 0.12), swatch="charcoal"),
         nk.box("dn_slot", (0.04, 0.025, 0.14), loc=(0, -0.225, 0.17), swatch="sky"),
         nk.box("dn_screen", (0.16, 0.02, 0.08), loc=(0.05, -0.215, 0.39), swatch="sky"),
         nk.box("dn_btn", (0.04, 0.02, 0.03), loc=(-0.14, -0.22, 0.41), swatch="mint")]
    return nk.finish("PROP_DNAAnalyser", p)
