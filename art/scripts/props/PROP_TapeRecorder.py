"""B01 Cassette tape recorder: body, two reels behind a window, piano-key buttons, red record key. Faces -Y. 0.24 x 0.15 x 0.07 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("tr_body", (0.24, 0.15, 0.055), loc=(0, 0, 0), swatch="charcoal", bevel=0.008),
         nk.box("tr_window", (0.13, 0.07, 0.006), loc=(0.03, 0.02, 0.055), swatch="sky"),
         nk.box("tr_grille", (0.06, 0.08, 0.004), loc=(-0.08, 0.02, 0.055), swatch="black")]
    for x in (-0.005, 0.065):
        p.append(nk.cylinder(f"tr_reel{x}", 0.018, 0.006, loc=(x, 0.02, 0.058), verts=8, swatch="white"))
    for i in range(5):
        p.append(nk.box(f"tr_key{i}", (0.03, 0.03, 0.014), loc=(-0.07 + i * 0.035, -0.055, 0.05), swatch="red" if i == 0 else "slate"))
    return nk.finish("PROP_TapeRecorder", p)
