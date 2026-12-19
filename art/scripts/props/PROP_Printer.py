"""A09 Printer: chunky floor office printer on its paper cabinet. Front (-Y) has the output tray and status light. 0.8 x 0.7 x 1.0 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("pr_cabinet", (0.78, 0.66, 0.52), swatch="steel", bevel=0.02),
         nk.box("pr_drawer1", (0.66, 0.02, 0.18), loc=(0, -0.335, 0.29), swatch="offwhite", bevel=0.005),
         nk.box("pr_drawer2", (0.66, 0.02, 0.18), loc=(0, -0.335, 0.06), swatch="offwhite", bevel=0.005),
         nk.box("pr_handle1", (0.2, 0.03, 0.025), loc=(0, -0.35, 0.42), swatch="charcoal"),
         nk.box("pr_handle2", (0.2, 0.03, 0.025), loc=(0, -0.35, 0.19), swatch="charcoal"),
         nk.box("pr_body", (0.8, 0.7, 0.36), loc=(0, 0, 0.52), swatch="offwhite", bevel=0.04),
         nk.box("pr_top", (0.66, 0.5, 0.1), loc=(0, 0.06, 0.88), swatch="offwhite", bevel=0.03),
         nk.box("pr_slot", (0.5, 0.04, 0.05), loc=(0, -0.29, 0.79), swatch="black"),
         nk.box("pr_tray", (0.46, 0.26, 0.02), loc=(0, -0.38, 0.74), swatch="charcoal", bevel=0.005),
         nk.box("pr_panel", (0.22, 0.04, 0.1), loc=(0.27, -0.34, 0.86), swatch="charcoal", bevel=0.01),
         nk.box("pr_light", (0.04, 0.02, 0.03), loc=(0.33, -0.365, 0.89), swatch="mint"),
         nk.box("pr_paper", (0.34, 0.2, 0.012), loc=(0, -0.37, 0.76), swatch="cream")]
    return nk.finish("PROP_Printer", p)
