class_name CharacterLook
## Applies a cosmetics dictionary to an instance of CHAR_Base.glb.
## P31: the female body is the same list of meshes cut to another shape (CHAR_Female.glb). They hang on the same skeleton,
## so changing body swaps meshes and nothing else: clips, bones and every reference to the visual stay.
## Used by players, the wardrobe preview and the mugshot reveal so they always match.

const SCENE_PATH: String = "res://assets/models/characters/CHAR_Base.glb"
const FEMALE_PATH: String = "res://assets/models/characters/CHAR_Female.glb"
## P19-04: the office characters' outfits, in the same glb. Never shown on a player.
const NPC_OUTFITS: Array[String] = ["COS_NPC_Janitor", "COS_NPC_Receptionist", "COS_NPC_IT", "COS_NPC_Intern"]
## P6-05 clips inside CHAR_Base.glb (keyed by art/scripts/characters/CHAR_Anims.py).
const CLIPS: Array[String] = ["Idle", "Walk", "Run", "Sit", "Carry", "Pose_Thumbs", "Pose_Point", "Pose_Cheer", "Intro_Tip", "Intro_Trip", "Intro_Wind",
	"Emote_Wave", "Emote_Clap", "Emote_Facepalm", "Emote_Guns", "Emote_Point", "Emote_Shrug", "Emote_Salute", "Emote_Gasp", "Emote_Dance", "Emote_Five", "Emote_Slap", "Emote_Hanging"]
const POSE_CLIPS: Array[String] = ["Pose_Thumbs", "Pose_Point", "Pose_Cheer"]

static var _female: Dictionary = {}  # mesh name -> Mesh
static var _tints: Dictionary = {}  # Color -> StandardMaterial3D


static func instantiate() -> Node3D:
	var n := (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	Toon.apply(n, 0.014)  # P6-01: toon bands, rim and outline on every character
	for outfit: String in NPC_OUTFITS:
		(n.find_child(outfit, true, false) as MeshInstance3D).visible = false
	var ap := animator(n)
	if ap:
		for clip: StringName in ap.get_animation_list():
			ap.get_animation(clip).loop_mode = Animation.LOOP_NONE if clip.begins_with("Intro_") or clip.begins_with("Emote_") else Animation.LOOP_LINEAR
	return n


## The glb's AnimationPlayer, switched to manual stepping (players layer carry/head on top), or null.
static func animator(visual: Node3D) -> AnimationPlayer:
	var ap := visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return ap


static func apply(visual: Node3D, c: Dictionary) -> void:
	var look := Closet.clean(c)
	_wear(visual, Closet.worn(look), int(look["body"]), Palette.SKIN[int(look["skin"])], Palette.HAIR[int(look["hair"])])


## Shows exactly these clothes on this body and hides every other piece in the glb.
static func _wear(visual: Node3D, worn: Array[String], body: int, skin: Color, hair: Color) -> void:
	var top := 0.0
	var hat := ""
	for m: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		var piece := String(m.name)
		if not (piece == "CHAR_Base" or piece.begins_with("COS_")):
			continue  # something HatFx added
		m.visible = piece == "CHAR_Base" or piece in worn
		if not m.visible:
			continue
		_cut(m, body)
		_tint(m, skin, hair)
		top = maxf(top, m.mesh.get_aabb().end.y)
		if piece.begins_with("COS_Hat_"):
			hat = piece
	visual.set_meta(&"top", top)
	HatFx.wear(visual, hat)


## How tall somebody stands, hat included.
static func height(visual: Node3D) -> float:
	return float(visual.get_meta(&"top", 1.6))


## Puts the right body's version of a piece on. Hats have only one: both heads are the same from the eyes up.
static func _cut(m: MeshInstance3D, body: int) -> void:
	if not m.has_meta(&"first"):
		m.set_meta(&"first", m.mesh)
	if body == 1 and _female.is_empty():
		var n := (load(FEMALE_PATH) as PackedScene).instantiate()
		Toon.apply(n, 0.014)
		for f: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			_female[String(f.name)] = f.mesh
		n.free()
	var want: Mesh = _female.get(String(m.name), m.get_meta(&"first")) if body == 1 else m.get_meta(&"first")
	if m.mesh != want:
		m.mesh = want


## Skin, hair, and the parts of a hat that shine by themselves.
static func _tint(m: MeshInstance3D, skin: Color, hair: Color) -> void:
	for i: int in m.mesh.get_surface_count():
		var mat := m.mesh.surface_get_material(i)
		var mname := mat.resource_name if mat else ""
		var over: Material = null
		if mname.begins_with("MAT_NKTA_Skin"):
			over = _paint(skin)
		elif mname.begins_with("MAT_NKTA_Hair"):
			over = _paint(hair)
		elif mname.begins_with("MAT_NKTA_Glow"):
			over = HatFx.glow()
		m.set_surface_override_material(i, over)


static func _paint(c: Color) -> StandardMaterial3D:
	if not _tints.has(c):
		var tint := StandardMaterial3D.new()
		tint.albedo_color = c
		tint.roughness = 0.85
		Toon.toonify(tint)
		_tints[c] = tint
	return _tints[c]


## P19-04: an office character: one outfit, plus any of the ordinary accessories.
static func apply_npc(visual: Node3D, outfit: String, skin: int, hair: int, extras: Array[String], body: int = 0) -> void:
	var worn: Array[String] = [outfit, "COS_Hair_Short", "COS_Shoes_Black"]
	worn.append_array(extras)
	_wear(visual, worn, body, Palette.SKIN[skin], Palette.HAIR[hair])


static func bones(visual: Node3D) -> Dictionary:
	## Returns {"skeleton": Skeleton3D, "index": {name: idx}, "rest": {name: Quaternion}}.
	var sk := visual.find_child("Skeleton3D", true, false) as Skeleton3D
	var index := {}
	var rest := {}
	if sk:
		for i: int in sk.get_bone_count():
			index[sk.get_bone_name(i)] = i
			rest[sk.get_bone_name(i)] = sk.get_bone_rest(i).basis.get_rotation_quaternion()
	return {"skeleton": sk, "index": index, "rest": rest}
