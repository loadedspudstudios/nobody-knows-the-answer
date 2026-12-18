class_name RoleDesk
extends StaticBody3D
## P2-08: the desk computer. In the lobby, using it claims (or un-claims) that desk's role.

var role: String = Roles.LEAD
var _tag: Label3D


func _ready() -> void:
	_tag = Label3D.new()
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = 36
	_tag.pixel_size = 0.0022
	_tag.outline_size = 10
	_tag.position = Vector3(0, 0.42, 0)
	add_child(_tag)
	refresh()


func _director() -> Director:
	return get_tree().current_scene.get_node_or_null("Director") as Director


func claimants() -> Array:
	var d := _director()
	var out: Array = []
	if d:
		for id: int in d.claims:
			if d.claims[id] == role:
				out.append(id)
	return out


func refresh() -> void:
	if _tag == null:
		return
	var d := _director()
	if d and not d.roles.is_empty():
		var holders: Array = []
		for id: int in d.roles:
			if role in d.roles[id]:
				holders.append(Net.display_name(id))
		_tag.text = "%s\n%s" % [Roles.NAMES[role], ", ".join(holders)]
		_tag.modulate = Color(1, 1, 0.85)
		return
	var names := claimants().map(func(id: int) -> String: return Net.display_name(id))
	_tag.text = "%s\n%s" % [Roles.NAMES[role], "claimed by " + ", ".join(names) if not names.is_empty() else "(unclaimed)"]
	_tag.modulate = Color(1, 1, 0.85) if names.is_empty() else Palette.player_color(Net.color_index(claimants()[0]))


func get_prompt(player: Player) -> String:
	if Session.state == Session.State.INVESTIGATION:
		var d := _director()
		if d and role in d.roles.get(player.peer_id, []):
			return "[E] Use %s" % Roles.STATIONS[role]
		return "%s (not your station)" % Roles.STATIONS[role]
	if Session.state != Session.State.LOBBY:
		return "%s computer" % Roles.NAMES[role]
	if player.peer_id in claimants():
		return "[E] Un-claim %s" % Roles.NAMES[role]
	return "[E] Claim %s" % Roles.NAMES[role]


func host_interact(player: Player) -> void:
	var d := _director()
	if d == null:
		return
	if Session.state == Session.State.INVESTIGATION:
		if role in d.roles.get(player.peer_id, []):
			_open_station.rpc_id(player.peer_id)
		return
	d.host_claim(player.peer_id, role)


@rpc("authority", "call_local", "reliable")
func _open_station() -> void:
	var ui := get_tree().current_scene.get_node_or_null("StationUI")
	if ui:
		ui.call("open", role)
