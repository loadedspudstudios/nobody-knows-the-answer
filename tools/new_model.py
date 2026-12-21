"""Model pipeline step 2: start a new prop from the plan template (docs/06_Model_Pipeline.md).

  python3 tools/new_model.py PROP_Name "One-line brief: what it is, where it sits, how close players get"

Writes art/scripts/props/PROP_Name.py with a PLAN to fill in and empty blockout()/detail() stages.
Fill in the PLAN before writing geometry.
"""
import os, sys

TEMPLATE = '''"""{name}: {brief}. Faces -Y."""
import math
import nkta_helpers as nk

# Step 2: the model plan. Fill this in before building geometry; validate() checks the model against it.
PLAN = {{
    "name": "{name}",
    "brief": "{brief}",
    "category": "prop",               # prop | furniture | room
    "dims_m": (0.3, 0.3, 0.3),        # x, y, z in metres (validate() allows +-15%, or set "dims_tol")
    "tris": (100, 600),               # budget, see docs/06_Model_Pipeline.md section 3
    "swatches": ["beige"],            # palette swatches it may use (nkta_helpers.PALETTE)
    "silhouette": "what must read from 3 m away",
    "parts": {{
        "primary": "the 3 to 6 big shapes",
        "secondary": "small parts, trims, colour breakup",
    }},
    "materials": "which swatch goes where",
    "collision": "box | none | custom",
    # "origin": "custom",             # only when the pivot is not the base centre (hinges)
}}


def blockout():
    """Step 3: primary shapes only (rendered in clay)."""
    return [
        nk.rbox("{short}_body", PLAN["dims_m"], swatch="beige", radius=0.02),
    ]


def detail(parts):
    """Step 4: secondary shapes, bevels and colour breakup added to the blockout."""
    return parts


def build():
    return nk.finish(PLAN["name"], detail(blockout()))
'''

if __name__ == "__main__":
    if len(sys.argv) < 3 or not sys.argv[1].startswith(("PROP_", "FURN_")):
        sys.exit(__doc__)
    name, brief = sys.argv[1], sys.argv[2].replace('"', "'")
    path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "scripts", "props", name + ".py")
    if os.path.exists(path):
        sys.exit(f"{path} already exists")
    short = "".join(c for c in name.split("_", 1)[1] if c.isupper()).lower() or "m"
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(TEMPLATE.format(name=name, brief=brief, short=short))
    print("wrote", path)
