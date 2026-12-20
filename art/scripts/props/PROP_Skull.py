"""B02 Joke skull for the lab shelf. Faces -Y. 0.14 x 0.18 x 0.16 m."""
import nkta_helpers as nk
def build():
    p = [nk.sphere("sk_cranium", 0.075, loc=(0, 0.02, 0.09), swatch="cream", segments=10, rings=7, scale=(0.95, 1.1, 1.0)),
         nk.box("sk_jaw", (0.08, 0.07, 0.04), loc=(0, -0.04, 0.0), swatch="cream", bevel=0.01)]
    for x in (-0.026, 0.026):
        p.append(nk.sphere(f"sk_eye{x}", 0.017, loc=(x, -0.058, 0.085), swatch="black", segments=6, rings=4))
    p.append(nk.box("sk_nose", (0.014, 0.01, 0.02), loc=(0, -0.07, 0.05), swatch="black"))
    return nk.finish("PROP_Skull", p)
