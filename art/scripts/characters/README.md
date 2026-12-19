# Characters

`CHAR_Base.py` builds the scripted low-poly character mockup (task P2-01, Josh's Q5 answer: Claude scripts it, Josh polishes).

- One armature `CHAR_Rig` (17 bones, rigid-part skinning: every body part follows exactly one bone, so no weight painting).
- `CHAR_Base` body, 1,120 tris, 1.58 m tall without a hat. Material slots `MAT_NKTA_Skin` and `MAT_NKTA_Hair` let Godot recolor for 3 skin tones and 3 hair colors.
- 8 cosmetics as separate skinned meshes, toggled by visibility in Godot:
  - Hats: `COS_Hat_Fedora`, `COS_Hat_Cap` (no hat = both hidden)
  - Outfits: `COS_Outfit_ShirtTie`, `COS_Outfit_Hawaiian`, `COS_Outfit_Trench`
  - Accessories: `COS_Acc_Glasses`, `COS_Acc_Lanyard`, `COS_Acc_Headset`
- Faces -Y in Blender (+Z after glTF export).

Outputs: `assets/models/characters/CHAR_Base.glb`, `art/blender/CHAR_Base.blend`, preview `docs/img/character_lineup.png`.

Polish ideas for Josh: rounder head silhouette, hair variants, face decal planes for expressions, a skirt bone for the trench coat so it doesn't clip when walking.

## Animation clips (P6-05)

`CHAR_Anims.py` keys the first-pass clips on `CHAR_Rig`: Idle, Walk, Run, Sit, Carry (arms only), Pose_Thumbs,
Pose_Point, Pose_Cheer. Rebuild the glb with `python3 tools/build_character.py` (pip `bpy`), or in Blender run
`CHAR_Base.build()` then `CHAR_Anims.build_actions(rig)` and `CHAR_Anims.export(rig, path)`. Godot finds clips by
name, so polished versions can replace these one at a time. Preview: `docs/img/anim_clips_v1.png`.

