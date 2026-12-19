"""B14 Stack of three fat case binders (concept: CASE FILES / ARCHIVE / CLOSED CASES); Godot adds the label text
on the spine strips that face -Y. 0.5 x 0.36 x 0.24 m."""
import nkta_helpers as nk
def build():
    p = []
    for i, (sw, dx) in enumerate([("khaki", 0.0), ("mustard", 0.015), ("khaki", -0.01)]):
        z = i * 0.08
        p += [nk.box(f"fs_b{i}", (0.46, 0.34, 0.075), loc=(dx, 0, z), swatch=sw, bevel=0.008),
              nk.box(f"fs_pages{i}", (0.44, 0.32, 0.05), loc=(dx + 0.012, 0.004, z + 0.012), swatch="offwhite"),
              nk.box(f"fs_tag{i}", (0.2, 0.01, 0.045), loc=(dx, -0.172, z + 0.015), swatch="offwhite")]
    return nk.finish("PROP_FolderStack", p)
