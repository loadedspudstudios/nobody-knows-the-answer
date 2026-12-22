class_name RoleDesk
extends StaticBody3D
## P2-08: the desk computer. In the lobby, using it claims (or un-claims) that desk's role.
## P18-12: the Lead has no desk; their computer stands on the central island.

var role: String = Roles.LEAD
var _tag: Label3D
var _lamp: MeshInstance3D
var _lamp_light: OmniLight3D
var _blue: Node3D  # P19-05


func _ready() -> void:
	_tag = Label3D.new()
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = 36
	_tag.pixel_size = 0.0022
	_tag.outline_size = 10
	_tag.position = Vector3(0, 0.52, 0)  # P14-03: clears the request lamp
	add_child(_tag)
	_build_lamp()
	refresh()


func _build_lamp() -> void:
	## A little red bulb on a stalk on top of the monitor. Its base sits 1 cm above the monitor so no faces touch.
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.018
	cyl.bottom_radius = 0.025
	cyl.height = 0.05
	base.mesh = cyl
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Palette.COLORS["charcoal"]
	Toon.toonify(bm)
	base.material_override = bm
	base.position = Vector3(0.22, 0.275, -0.01)  # monitor top is at 0.24
	add_child(base)
	_lamp = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.032
	sph.height = 0.064
	_lamp.mesh = sph
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.12, 0.1)
	m.emission = Color(1.0, 0.3, 0.15)
	m.emission_energy_multiplier = 2.0
	_lamp.material_override = m
	_lamp.position = Vector3(0.22, 0.33, -0.01)
	_lamp.name = "RequestLamp"
	add_child(_lamp)
	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = Color(1.0, 0.3, 0.15)
	_lamp_light.light_energy = 0.6
	_lamp_light.omni_range = 1.2
	_lamp_light.position = _lamp.position + Vector3(0, 0.05, 0.05)
	_lamp_light.visible = false
	add_child(_lamp_light)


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


func _leads_lamps() -> Dictionary:
	var o := get_tree().get_first_node_in_group("office")
	var l: Leads = o.get_node_or_null("Leads") as Leads if o else null
	return l.lamps if l else {}


## P14-03: the request lamp on top of the monitor lights while a slip waits for this station (public: no slip data).
func refresh_lamp() -> void:
	if _lamp == null:
		return
	var on := int(_leads_lamps().get(role, 0)) > 0 and Session.state == Session.State.INVESTIGATION
	(_lamp.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.25, 0.15) if on else Color(0.35, 0.12, 0.1)
	(_lamp.material_override as StandardMaterial3D).emission_enabled = on
	_lamp_light.visible = on


## P19-05: a crash turns the screen blue until somebody reboots it (every peer).
func set_crashed(on: bool) -> void:
	if (_blue != null) == on:
		return
	if not on:
		_blue.queue_free()
		_blue = null
		return
	_blue = Node3D.new()
	_blue.position = Vector3(0, 0.052, 0.187)  # just in front of the CRT's desktop picture
	add_child(_blue)
	var quad := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 0.272)
	quad.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.08, 0.2, 0.85)
	quad.material_override = m
	_blue.add_child(quad)
	var l := Label3D.new()
	l.text = ":(\nA THING\nHAPPENED"
	l.font = Fonts.terminal()
	l.font_size = 64
	l.pixel_size = 0.0013
	l.outline_size = 0
	l.position.z = 0.004
	_blue.add_child(l)


func _interruptions() -> Interruptions:
	return get_tree().current_scene.get_node_or_null("Interruptions") as Interruptions


func get_prompt(player: Player) -> String:
	if Session.state == Session.State.INVESTIGATION:
		var i := _interruptions()
		var trouble := i.desk_prompt(role, player.peer_id) if i else ""
		if trouble != "":
			return trouble
		var d := _director()
		if d and role in d.roles.get(player.peer_id, []):
			var slips := int(_leads_lamps().get(role, 0))
			return "[E] Use %s%s" % [Roles.STATIONS[role], "  (📨 %d request slip%s)" % [slips, "" if slips == 1 else "s"] if slips > 0 else ""]
		var a := Assist.of(self)
		var help := a.prompt("station:" + role, global_position, player.peer_id) if a else ""
		return help if help != "" else "%s (not your station)" % Roles.STATIONS[role]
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
		var i := _interruptions()
		if i and i.host_desk_blocked(role, player):
			return  # P19-05: crashed (this starts the reboot) or buried under a parcel
		if role in d.roles.get(player.peer_id, []):
			_open_station.rpc_id(player.peer_id)
			return
		var a := Assist.of(self)
		if a:
			a.host_offer(player.peer_id, "station:" + role, global_position)  # P14-04
		return
	d.host_claim(player.peer_id, role)


@rpc("authority", "call_local", "reliable")
func _open_station() -> void:
	var ui := get_tree().current_scene.get_node_or_null("StationUI")
	if ui:
		ui.call("open", role)
