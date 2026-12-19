"""B13 Steel shelving unit (every reference room): 4 uprights, 5 shelves. Faces -Y. 1.0 x 0.45 x 1.9 m."""
import nkta_helpers as nk
def build():
    p = []
    for x in (-0.48, 0.48):
        for y in (-0.2, 0.2):
            p.append(nk.box(f"ss_post{x}{y}", (0.04, 0.04, 1.9), loc=(x, y, 0), swatch="slate"))
    for i in range(5):
        p.append(nk.box(f"ss_shelf{i}", (1.0, 0.44, 0.025), loc=(0, 0, 0.08 + i * 0.44), swatch="steel", bevel=0.004))
    return nk.finish("PROP_SteelShelf", p)
