"""B03 CCTV console desk: long grey top on a drawer bank and a panel leg. Front (chair side) is -Y. 2.2 x 0.8 x 0.76 m."""
import nkta_helpers as nk
def build():
    p = [nk.box("cd_top", (2.2, 0.8, 0.05), loc=(0, 0, 0.71), swatch="slate", bevel=0.012),
         nk.box("cd_bank", (0.5, 0.72, 0.71), loc=(-0.8, 0.02, 0), swatch="charcoal"),
         nk.box("cd_leg", (0.06, 0.72, 0.71), loc=(1.04, 0.02, 0), swatch="charcoal"),
         nk.box("cd_modesty", (1.5, 0.03, 0.4), loc=(0.25, 0.36, 0.3), swatch="charcoal")]
    for i in range(3):
        z = 0.08 + i * 0.21
        p.append(nk.box(f"cd_dr{i}", (0.46, 0.02, 0.18), loc=(-0.8, -0.35, z), swatch="slate"))
        p.append(nk.box(f"cd_h{i}", (0.16, 0.02, 0.02), loc=(-0.8, -0.365, z + 0.12), swatch="black"))
    return nk.finish("PROP_ConsoleDesk", p)
