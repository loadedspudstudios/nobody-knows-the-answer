class_name CharacterLook
## Applies a cosmetics dictionary to an instance of CHAR_Base.glb.
## Used by players, the wardrobe preview and the mugshot reveal so they always match.

const SCENE_PATH: String = "res://assets/models/characters/CHAR_Base.glb"
const HATS: Array[String] = ["COS_Hat_Fedora", "COS_Hat_Cap", ""]
const OUTFITS: Array[String] = ["COS_Outfit_ShirtTie", "COS_Outfit_Hawaiian", "COS_Outfit_Trench"]
const ACCESSORIES: Array[String] = ["COS_Acc_Glasses", "COS_Acc_Lanyard", "COS_Acc_Headset"]
## Rule of Three labels shown in the wardrobe.
const LABELS: Dictionary = {
	"hat": ["Fedora", "Baseball cap", "No hat"],
	"outfit": ["Shirt and terrible tie", "Hawaiian shirt", "Detective trench coat"],
	"accessory": ["Oversized glasses", "Office lanyard", "Headset"],
	"skin": ["Light", "Medium", "Dark"],
	"hair": ["Black", "Brown", "Ginger"],
}
const CATEGORIES: Array[String] = ["hat", "outfit", "accessory", "skin", "hair"]


## P6-05 clips inside CHAR_Base.glb (keyed by art/scripts/characters/CHAR_Anims.py).
const CLIPS: Array[String] = ["Idle", "Walk", "Run", "Sit", "Carry", "Pose_Thumbs", "Pose_Point", "Pose_Cheer"]
const POSE_CLIPS: Array[String] = ["Pose_Thumbs", "Pose_Point", "Pose_Cheer"]


static func instantiate() -> Node3D:
	var n := (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	Toon.apply(n, 0.014)  # P6-01: toon bands, rim and outline on every character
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
	var show: Array[String] = [HATS[c.get("hat", 0)], OUTFITS[c.get("outfit", 0)], ACCESSORIES[c.get("accessory", 0)]]
	for list: Array[String] in [HATS, OUTFITS, ACCESSORIES]:
		for mesh_name: String in list:
			if mesh_name.is_empty():
				continue
			var m := visual.find_child(mesh_name, true, false) as MeshInstance3D
			if m:
				m.visible = mesh_name in show
	var body := visual.find_child("CHAR_Base", true, false) as MeshInstance3D
	if body == null:
		return
	for i: int in body.mesh.get_surface_count():
		var mat := body.mesh.surface_get_material(i)
		var mname := mat.resource_name if mat else ""
		if mname.begins_with("MAT_NKTA_Skin") or mname.begins_with("MAT_NKTA_Hair"):
			var tint := StandardMaterial3D.new()
			tint.albedo_color = Palette.SKIN[c.get("skin", 1)] if mname.begins_with("MAT_NKTA_Skin") else Palette.HAIR[c.get("hair", 1)]
			tint.roughness = 0.85
			Toon.toonify(tint)
			body.set_surface_override_material(i, tint)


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
