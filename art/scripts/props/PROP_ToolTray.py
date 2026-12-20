"""B02 Blue instrument mat with tweezers, scalpel and probe. 0.36 x 0.22 x 0.02 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("tr_mat", (0.36, 0.22, 0.006), loc=(0, 0, 0), swatch="blue")]
    for i, (w, l) in enumerate(((0.008, 0.16), (0.01, 0.14), (0.006, 0.18))):
        o = nk.box(f"tr_tool{i}", (l, w, 0.008), loc=(0, 0, 0.006), swatch="steel")
        o.rotation_euler = (0, 0, 0.35)
        nk.place(o, (-0.02 + i * 0.04, -0.04 + i * 0.04, 0.01))
        p.append(o)
    return nk.finish("PROP_ToolTray", p)
