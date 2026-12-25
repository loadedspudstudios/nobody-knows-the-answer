class_name SuspectStandIn
extends Node3D
## P10-02: the suspect in the interview chair. Built from the case's public suspect list (names only):
## each name always maps to the same mugshot cosmetics. Sits, fidgets, and bobs when answering.
## The fidget is the same on every screen except behind the glass, where a question that comes close makes it worse (a tell only
## the observer's client shows; the interviewer's client never learns that).

var _visual: Node3D
var _anim: AnimationPlayer
var _name_tag: Label3D
var _shown_index: int = -1
var _talk_seq: int = 0
var _talk_t: float = 0.0
var _t: float = 0.0


func _iv() -> Interrogation:
	var office := get_tree().get_first_node_in_group("office")
	return office.get_node_or_null("Interrogation") as Interrogation if office else null


func _inv() -> Investigation:
	var office := get_tree().get_first_node_in_group("office")
	return office.get_node_or_null("Investigation") as Investigation if office else null


static func cosmetics_for(suspect_name: String) -> Dictionary:
	## Deterministic "mugshot" look from the name, so every peer builds the same suspect.
	var h := absi(suspect_name.hash())
	return {"hat": h % 3, "outfit": (h / 3) % 3, "face": [0, 2, 1][(h / 9) % 3], "neck": [0, 1, 0][(h / 9) % 3], "skin": (h / 27) % 3, "hair": (h / 81) % 3}


func _ready() -> void:
	_visual = CharacterLook.instantiate()
	_visual.position.y = -0.4
	add_child(_visual)
	_anim = CharacterLook.animator(_visual)
	if _anim and _anim.has_animation("Sit"):
		_anim.play("Sit")
	_name_tag = Label3D.new()
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.font_size = 32
	_name_tag.pixel_size = 0.0022
	_name_tag.outline_size = 10
	_name_tag.position = Vector3(0, 1.55, 0)
	add_child(_name_tag)
	visible = false
	var iv := _iv()
	if iv:
		iv.public_changed.connect(_refresh)


func _refresh() -> void:
	var iv := _iv()
	var inv := _inv()
	if iv == null or inv == null:
		return
	var idx := iv.suspect_index
	if idx < 0 or idx >= inv.suspects.size():
		visible = false
		_shown_index = -1
		return
	if idx != _shown_index:
		_shown_index = idx
		var n: String = inv.suspects[idx]
		CharacterLook.apply(_visual, cosmetics_for(n))
		_name_tag.text = n
	if iv.talk_seq != _talk_seq:
		_talk_seq = iv.talk_seq
		_talk_t = 1.2
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _anim:
		_anim.advance(delta)
	var iv := _iv()
	var nerves := 0.25
	if iv and iv.observer_view.has("signs"):  # behind the glass only
		nerves = 0.25 + float(iv.observer_view["hits"]) * 0.3 + (0.8 if not (iv.observer_view["signs"] as Array).is_empty() else 0.0)
	_talk_t = maxf(0.0, _talk_t - delta)
	var talk := sin(_t * 18.0) * 0.012 * (1.0 if _talk_t > 0.0 else 0.0)
	_visual.position.y = -0.4 + absf(talk)
	_visual.rotation.y = sin(_t * 2.3) * 0.05 * nerves + sin(_t * 7.1) * 0.025 * nerves * nerves
	_visual.rotation.z = sin(_t * 1.7) * 0.02 * nerves
