class_name LayoutTest
extends Node
## P18-12 to P18-16 checks inside the normal autotest: the Lead claims at the island, every other desk stands by
## its own room, the case drawers and the Supervisor's blinds work and look the same on every client.
## Also the --layout_shots screenshots.

const LETTERS: Array = ["A", "B", "C", "D", "E", "F"]

var _seen: Dictionary = {}  # peer -> what that client sees


func _office() -> Node3D:
	return get_tree().current_scene as Node3D


func _sup() -> SupervisorRoom:
	return _office().get_node("SupervisorRoom") as SupervisorRoom


func _drawer(letter: String) -> CaseDrawer:
	return _office().get_node("CentralIsland/Drawer" + letter) as CaseDrawer


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Every client's view of [open drawers, blinds], once they have all answered.
func _views() -> Array:
	_seen = {}
	_ask.rpc()
	var end := Time.get_ticks_msec() + 4000
	while _seen.size() < Net.players.size() - 1 and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return _seen.values()


@rpc("authority", "reliable")
func _ask() -> void:
	_answer.rpc_id(1, [LETTERS.filter(func(l: String) -> bool: return _drawer(l).open), _sup().blinds])


@rpc("any_peer", "reliable")
func _answer(v: Array) -> void:
	if multiplayer.is_server():
		_seen[multiplayer.get_remote_sender_id()] = v


func _everyone_sees(open: Array, blinds: SupervisorRoom.Blinds) -> bool:
	var views := await _views()
	return views.size() == Net.players.size() - 1 and views.all(func(v: Array) -> bool: return v[0] == open and v[1] == blinds)


func host_run() -> Dictionary:
	var out := {}
	var o := _office()
	var d := o.get_node("Director") as Director
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	# P18-12: the Lead's computer is on the island, within reach of someone standing at the drawers.
	var lead := o.get_node("LeadDesk/Computer") as RoleDesk
	out["lead_station_on_island"] = Vector2(lead.global_position.x, lead.global_position.z).length() < 0.6 and lead.global_position.y > 0.95
	me.global_position = Vector3(0, 0.05, 1.1)
	await _wait(0.1)
	me.request_interact.rpc_id(1, lead.get_path())
	out["lead_claimed_at_island"] = d.claims.get(1, "") == Roles.LEAD
	me.request_interact.rpc_id(1, lead.get_path())
	out["lead_unclaimed_at_island"] = not d.claims.has(1)
	# P18-14: each desk is nearer to its own room's door than any other desk; the fifth desk claims nothing.
	for pair: Array in [[Roles.FORENSIC, "forensics"], [Roles.INTEL, "cctv"]]:
		var door: Array = o.get("SIDE_ROOMS").filter(func(r: Array) -> bool: return r[0] == pair[1])[0]
		var at := Vector3(door[3] * o.get("W") / 2, 0, door[4])
		var best := ""
		for n: String in ["ForensicBench", "IntelDesk", "FieldDesk", "OpenDesk"]:
			if best == "" or (o.get_node(n) as Node3D).position.distance_to(at) < (o.get_node(best) as Node3D).position.distance_to(at):
				best = n
		out["desk_by_its_room_" + pair[1]] = best == Roles.DESKS[pair[0]]
	out["fifth_desk_is_free"] = not (o.get_node("OpenDesk/Computer") is RoleDesk) and o.get_node("LunchPlacard") is Fixture
	# P18-13: one drawer per difficulty; every case has a folder; a shut drawer hands nothing out.
	var found: Array = []
	for i: int in LETTERS.size():
		out["p32_three_to_five_cases_in_" + LETTERS[i]] = _drawer(LETTERS[i]).folders.filter(func(f: CaseFolder) -> bool: return not f.summary().is_empty()).size() in [3, 4, 5]
		for f: CaseFolder in _drawer(LETTERS[i]).folders:
			var s := f.summary()
			if not s.is_empty():
				found.append(s["id"])
				out["drawer_sorted_%s" % s["id"]] = int(s["difficulty"]) == i + 1 and f.collision_layer == 0
	out["every_case_has_a_folder"] = found.size() == d.catalog.size()
	var a := _drawer("A")
	me.global_position = Vector3(-0.95, 0.05, 1.8)
	await _wait(0.1)
	me.request_interact.rpc_id(1, a.get_path())
	await _wait(CaseDrawer.SLIDE_S + 0.1)
	out["drawer_opens"] = a.open and is_equal_approx(a.position.z, a._home_z + CaseDrawer.PULL) and a.folders[0].collision_layer == 1
	out["drawer_seen_by_clients"] = await _everyone_sees(["A"], SupervisorRoom.Blinds.SHUT)
	# P32-02: the drawer under it would be hidden, so one shuts the other; a neighbour stays as it is.
	_drawer("D").host_set_open(true)
	await _wait(0.2)
	out["p32_bottom_drawer_shuts_the_top_one"] = await _everyone_sees(["D"], SupervisorRoom.Blinds.SHUT)
	a.host_set_open(true)
	_drawer("E").host_set_open(true)
	await _wait(0.2)
	out["p32_neighbours_stay_open"] = await _everyone_sees(["A", "E"], SupervisorRoom.Blinds.SHUT)
	_drawer("E").host_set_open(false)
	for i: int in LETTERS.size():
		if _drawer(LETTERS[i]).folders.size() < d.catalog.filter(func(c: Dictionary) -> bool: return int(c["difficulty"]) == i + 1).size():
			out["drawer_too_small"] = false
	# P18-16: the blinds follow the phone, a knock, a printer jam and the fire drill.
	var dist := o.get_node("Distractions") as Distractions
	var sup := _sup()
	dist.host_ring(1)
	await _wait(0.3)
	out["blinds_open_for_phone"] = sup.blinds == SupervisorRoom.Blinds.OPEN and await _everyone_sees(["A"], SupervisorRoom.Blinds.OPEN)
	dist.host_answer(1, 0.9)
	await _wait(0.5)
	out["blinds_linger_after_call"] = sup.blinds == SupervisorRoom.Blinds.OPEN
	await _wait(SupervisorRoom.HOLD_S)
	out["blinds_shut_after_call"] = sup.blinds == SupervisorRoom.Blinds.SHUT
	dist.host_fixture(o.get_node("SupervisorDoor") as Fixture, me)
	await _wait(0.2)
	out["blinds_peek_on_knock"] = sup.blinds == SupervisorRoom.Blinds.PEEK
	await _wait(SupervisorRoom.KNOCK_S)
	dist._c_jam(true, 0.0)
	await _wait(0.1)
	out["blinds_peek_on_jam"] = sup.blinds == SupervisorRoom.Blinds.PEEK
	dist.drill_until_ms = Time.get_ticks_msec() + 60000
	await _wait(0.1)
	out["blinds_hide_in_drill"] = sup.blinds == SupervisorRoom.Blinds.SHUT
	dist.drill_until_ms = 0
	dist._c_jam(false, 0.0)
	me.global_position = home
	for k: String in out:
		if not out[k]:
			print("[layout] FAILED ", k)
	return out


## Called once a case is being investigated: drawer A was left open in the lobby.
func during_case() -> Dictionary:
	var a := _drawer("A")
	var shut := not a.open
	a.host_interact(Player.find(get_tree(), 1))
	return {"drawers_shut_in_case": shut and not a.open}


# --- screenshots ---------------------------------------------------------------------------------

func shots(prefix: String, snap: Callable) -> void:
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	var sup := _sup()
	sup.random_peeks = false
	var dist := _office().get_node("Distractions") as Distractions
	var views: Array[Array] = [
		["island", Vector3(0.4, 0.05, 3.1), Vector3(0, 0.75, 0)],
		["island_back", Vector3(-2.2, 0.05, -2.6), Vector3(0, 0.8, 0)],
		["drawer", Vector3(-0.75, 0.05, 1.75), Vector3(-0.95, 0.7, 0.9)],
		["drawer_low", Vector3(0.95, 0.05, 1.85), Vector3(0.95, 0.3, 0.95)],
		["forensics", Vector3(-4.2, 0.05, 4.6), Vector3(-7.4, 1.0, 2.6)],
		["open_desk", Vector3(7.1, 0.05, 3.6), Vector3(6.2, 0.85, 2.45)],
		["intel", Vector3(4.2, 0.05, -0.2), Vector3(7.6, 1.0, -2.4)],
		["field", Vector3(-4.2, 0.05, -0.2), Vector3(-7.6, 1.0, -2.8)],
		["overview", Vector3(-8.8, 0.05, 6.0), Vector3(0, 0.8, -0.5)],
		["sup_shut", Vector3(7.6, 0.05, -1.7), Vector3(8.7, 1.35, -4.6)],
		["sup_peek", Vector3(8.9, 0.05, -2.6), Vector3(9.0, 1.45, -4.0)],
		["sup_open", Vector3(7.6, 0.05, -1.7), Vector3(8.7, 1.35, -4.6)],
		["sup_close", Vector3(9.1, 0.05, -3.2), Vector3(8.7, 1.1, -5.6)],
		["sup_west", Vector3(5.9, 0.05, -4.9), Vector3(8.7, 1.1, -5.6)],
	]
	for v: Array in views:
		match v[0]:
			"island":
				_drawer("A").host_set_open(false)
			"drawer":
				_drawer("A").host_set_open(true)
			"drawer_low":
				_drawer("A").host_set_open(false)
				_drawer("F").host_set_open(true)
			"forensics":
				_drawer("F").host_set_open(false)
			"sup_peek":
				sup.host_knock()
			"sup_open", "sup_close", "sup_west":
				dist.phone_ringing = true
				dist._ring_until = Time.get_ticks_msec() + 60000
		p.global_position = v[1]
		var look: Vector3 = v[2] - (v[1] + Vector3.UP * Player.EYE_HEIGHT)
		p.set("_yaw", atan2(-look.x, -look.z))
		p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))
		await _wait(1.1)
		await snap.call("%s_layout_%s.png" % [prefix, v[0]])
	dist.phone_ringing = false
