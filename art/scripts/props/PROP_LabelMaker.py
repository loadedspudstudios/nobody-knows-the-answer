"""P6-06 Label maker (the culprit behind the label chaos). 0.1 x 0.2 x 0.06 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("lm_body", (0.09, 0.19, 0.05), swatch="mustard", bevel=0.012),
         nk.box("lm_screen", (0.06, 0.04, 0.008), loc=(0, -0.05, 0.05), swatch="mint"),
         nk.box("lm_keys", (0.07, 0.09, 0.006), loc=(0, 0.03, 0.05), swatch="charcoal"),
         nk.box("lm_tape", (0.03, 0.05, 0.004), loc=(0, -0.11, 0.02), swatch="offwhite")]
    return nk.finish("PROP_LabelMaker", p)
