# Characters

`CHAR_Base.py` builds the scripted low-poly character mockup (task P2-01, Josh's Q5 answer: Claude scripts it, Josh polishes).

- One armature `CHAR_Rig` (17 bones, rigid-part skinning: every body part follows exactly one bone, so no weight painting).
- `CHAR_Base` body, 1,120 tris, 1.58 m tall without a hat. Material slots `MAT_NKTA_Skin` and `MAT_NKTA_Hair` let Godot recolor for 3 skin tones and 3 hair colors.
- The wardrobe as separate skinned meshes, toggled by visibility in Godot (`src/player/closet.gd` lists them with their labels
  and unlock rules): `COS_Hat_*`, `COS_Outfit_*`, `COS_Acc_*` (face), `COS_Neck_*`, `COS_Pants_*`, `COS_Shoes_*`. The body wears
  plain slacks and black shoes. New pieces go in `closet()`; every piece must layer over every other category.
- Faces -Y in Blender (+Z after glTF export).

Outputs: `assets/models/characters/CHAR_Base.glb`, `art/blender/CHAR_Base.blend`, preview `docs/img/character_lineup.png`.

Polish ideas for Josh: rounder head silhouette, hair variants, face decal planes for expressions, a skirt bone for the trench coat so it doesn't clip when walking.

## Animation clips (P6-05)

`CHAR_Anims.py` keys the first-pass clips on `CHAR_Rig`: Idle, Walk, Run, Sit, Carry (arms only), Pose_Thumbs,
Pose_Point, Pose_Cheer. Rebuild the glb with `python3 tools/build_character.py` (pip `bpy`), or in Blender run
`CHAR_Base.build()` then `CHAR_Anims.build_actions(rig)` and `CHAR_Anims.export(rig, path)`. Godot finds clips by
name, so polished versions can replace these one at a time. Preview: `docs/img/anim_clips_v1.png`.

