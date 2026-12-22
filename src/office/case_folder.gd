class_name CaseFolder
extends StaticBody3D
## P2-05: a case folder. Opening it shows the public summary to that player only.
## P18-13: folders lie in the island's drawers, sorted by difficulty.

var index: int = 0  # which case of its drawer's difficulty this folder holds
var drawer: CaseDrawer
var _label: Label3D
var _lock: Label3D


static func make(i: int, visual: Node3D) -> CaseFolder:
	var f := CaseFolder.new()
	f.name = "Folder%d" % (i + 1)
	f.index = i
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.24, 0.05, 0.33)
	col.shape = sh
	col.position.y = 0.01
	f.add_child(col)
	f.add_child(visual)
	f._label = Label3D.new()
	f._label.font_size = 48
	f._label.pixel_size = 0.00092
	f._label.modulate = Palette.COLORS["charcoal"]
	f._label.outline_size = 0
	f._label.rotation.x = -PI / 2
	f._label.position = Vector3(0, 0.0262, 0.0)
	f.add_child(f._label)
	f._lock = Label3D.new()
	f._lock.text = "LOCKED"
	f._lock.font_size = 48
	f._lock.pixel_size = 0.0012
	f._lock.modulate = Palette.COLORS["coral"]
	f._lock.outline_size = 0
	f._lock.rotation.x = -PI / 2
	f._lock.position = Vector3(0, 0.0268, -0.1)
	f._lock.visible = false
	f.add_child(f._lock)
	return f


func _director() -> Director:
	return get_tree().current_scene.get_node_or_null("Director") as Director


func summary() -> Dictionary:
	var d := _director()
	if d == null or drawer == null:
		return {}
	var mine: Array = d.catalog.filter(func(c: Dictionary) -> bool:
		return clampi(int(c["difficulty"]), 1, CaseDrawer.TIERS.size()) == drawer.tier + 1)
	return mine[index] if index < mine.size() else {}


func refresh() -> void:
	var s := summary()
	visible = not s.is_empty()
	collision_layer = 1 if visible and drawer.open else 0
	if s.is_empty():
		return
	_label.text = "CASE #%s\n%s" % [s["number"], CaseLibrary.stars(int(s["difficulty"]))]
	_lock.visible = not _director().is_unlocked(s)


func get_prompt(_player: Player) -> String:
	var s := summary()
	if s.is_empty():
		return ""
	if Session.state != Session.State.LOBBY:
		return "Case #%s: %s" % [s["number"], s["title"]]
	return "[E] Open Case #%s: %s" % [s["number"], s["title"]]


func host_interact(player: Player) -> void:
	if Session.state == Session.State.LOBBY and drawer.open and not summary().is_empty():
		_open.rpc_id(player.peer_id)


@rpc("authority", "call_local", "reliable")
func _open() -> void:
	var ui := get_tree().current_scene.get_node_or_null("LobbyUI")
	if ui:
		ui.call("open_folder", summary())
