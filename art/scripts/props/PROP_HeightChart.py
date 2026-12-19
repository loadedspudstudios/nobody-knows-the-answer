"""B01 Mugshot height-chart strip: white panel with slate bands every 0.3 m and tick marks. Faces -Y. 0.6 x 0.02 x 2.1 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("hc_panel", (0.6, 0.01, 2.1), loc=(0, 0, 0), swatch="white")]
    for i in range(7):
        z = 0.3 * i
        p.append(nk.box(f"hc_band{i}", (0.6, 0.014, 0.02), loc=(0, -0.003, z + 0.29), swatch="black"))
        for k in range(1, 3):
            p.append(nk.box(f"hc_tick{i}{k}", (0.12, 0.014, 0.008), loc=(-0.24, -0.003, z + k * 0.1), swatch="slate"))
    return nk.finish("PROP_HeightChart", p)
