class_name Fixture
extends StaticBody3D
## A lobby-mode office object. In the lobby, using it just shows a joke for everyone nearby.
## Later phases replace the behavior per state (printer prints, phone rings, island opens folders...).

var display_name: String = "thing"
var verb: String = "Use"
var lines: PackedStringArray = []
var _line_index: int = 0


func _distractions() -> Distractions:
	return get_tree().current_scene.get_node_or_null("Distractions") as Distractions


func get_prompt(player: Player) -> String:
	var d := _distractions()
	if d:
		var p := d.fixture_prompt(self, player)
		if not p.is_empty():
			return p
	return "[E] %s %s" % [verb, display_name]


func host_interact(player: Player) -> void:
	var d := _distractions()
	if d and d.host_fixture(self, player):
		return  # Phase 5 handled it (jam, phone, coffee, intercom, cover page)
	if lines.is_empty():
		return
	var line := lines[_line_index % lines.size()]
	_line_index += 1
	_show_line.rpc(line.replace("{name}", Net.display_name(player.peer_id)))


@rpc("authority", "call_local", "reliable")
func _show_line(text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = Color(1, 1, 0.9)
	label.position = Vector3(0, 1.6, 0)
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", 2.1, 2.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 2.5).set_delay(1.0)
	tw.tween_callback(label.queue_free)
