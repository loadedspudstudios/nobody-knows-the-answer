class_name CharacterLook
## Applies a cosmetics dictionary to an instance of CHAR_Base.glb.
## Used by players, the wardrobe preview and the mugshot reveal so they always match.

const SCENE_PATH: String = "res://assets/models/characters/CHAR_Base.glb"
## P19-04: the office characters' outfits, in the same glb. Never shown on a player.
const NPC_OUTFITS: Array[String] = ["COS_NPC_Janitor", "COS_NPC_Receptionist", "COS_NPC_IT", "COS_NPC_Intern"]
## P6-05 clips inside CHAR_Base.glb (keyed by art/scripts/characters/CHAR_Anims.py).
const CLIPS: Array[String] = ["Idle", "Walk", "Run", "Sit", "Carry", "Pose_Thumbs", "Pose_Point", "Pose_Cheer"]
const POSE_CLIPS: Array[String] = ["Pose_Thumbs", "Pose_Point", "Pose_Cheer"]


static func instantiate() -> Node3D:
	var n := (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	Toon.apply(n, 0.014)  # P6-01: toon bands, rim and outline on every character
	for outfit: String in NPC_OUTFITS:
		(n.find_child(outfit, true, false) as MeshInstance3D).visible = false
	var ap := animator(n)
	if ap:
		for clip: StringName in ap.get_animation_list():
			ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return n


## The glb's AnimationPlayer, switched to manual stepping (players layer carry/head on top), or null.
static func animator(visual: Node3D) -> AnimationPlayer:
	var ap := visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return ap


static func apply(visual: Node3D, c: Dictionary) -> void:
	var look := Closet.clean(c)
	var worn: Array[String] = []
	for cat: String in Closet.ITEMS:
		worn.append(str(Closet.ITEMS[cat][int(look[cat])][1]))
	_wear(visual, worn)
	for m: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if m.visible:
			_tint(m, int(look["skin"]), int(look["hair"]))


## Shows exactly these clothes and hides every other piece in the glb.
static func _wear(visual: Node3D, worn: Array[String]) -> void:
	for m: MeshInstance3D in visual.find_children("COS_*", "MeshInstance3D", true, false):
		m.visible = String(m.name) in worn


## The body's skin and hair, and bare shins under a pair of shorts (P21-05).
static func _tint(m: MeshInstance3D, skin: int, hair: int) -> void:
	for i: int in m.mesh.get_surface_count():
		var mat := m.mesh.surface_get_material(i)
		var mname := mat.resource_name if mat else ""
		if mname.begins_with("MAT_NKTA_Skin") or mname.begins_with("MAT_NKTA_Hair"):
			var tint := StandardMaterial3D.new()
			tint.albedo_color = Palette.SKIN[skin] if mname.begins_with("MAT_NKTA_Skin") else Palette.HAIR[hair]
			tint.roughness = 0.85
			Toon.toonify(tint)
			m.set_surface_override_material(i, tint)


## P19-04: an office character: one outfit, plus any of the ordinary accessories.
static func apply_npc(visual: Node3D, outfit: String, skin: int, hair: int, extras: Array[String]) -> void:
	var worn: Array[String] = [outfit]
	worn.append_array(extras)
	_wear(visual, worn)
	_tint(visual.find_child("CHAR_Base", true, false) as MeshInstance3D, skin, hair)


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
