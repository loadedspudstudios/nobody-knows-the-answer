# Characters

`CHAR_Base.py` builds the scripted low-poly character mockup (task P2-01, Josh's Q5 answer: Claude scripts it, Josh polishes).

- One armature `CHAR_Rig` (19 bones, rigid-part skinning: every body part follows exactly one bone, so no weight painting).
- `CHAR_Base` body, 1,120 tris, 1.58 m tall without a hat. Material slots `MAT_NKTA_Skin` and `MAT_NKTA_Hair` let Godot recolor for 3 skin tones and 3 hair colors.
- 8 cosmetics as separate skinned meshes, toggled by visibility in Godot:
  - Hats: `COS_Hat_Fedora`, `COS_Hat_Cap` (no hat = both hidden)
  - Outfits: `COS_Outfit_ShirtTie`, `COS_Outfit_Hawaiian`, `COS_Outfit_Trench`
  - Accessories: `COS_Acc_Glasses`, `COS_Acc_Lanyard`, `COS_Acc_Headset`
- Faces -Y in Blender (+Z after glTF export).

Outputs: `assets/models/characters/CHAR_Base.glb`, `art/blender/CHAR_Base.blend`, preview `docs/img/character_lineup.png`.

Polish ideas for Josh: rounder head silhouette, hair variants, face decal planes for expressions, a skirt bone for the trench coat so it doesn't clip when walking.
