class_name P28Test
extends Node
## P28 checks inside the autotest, and the pictures:  -- --host --screenshot=/tmp/x --p28_shots[=clips|icons|desks|ui|vote|room]


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _o() -> Node:
	return get_tree().current_scene


func _d() -> Director:
	return _o().get_node("Director") as Director


func _items() -> DeskItems:
	return _o().get_node("DeskItems") as DeskItems


func _em() -> Emotes:
	return _o().get_node("Emotes") as Emotes


var _fived: Dictionary = {}  # host: clients whose first high five was answered
var _moved: int = 0  # host: things carried off before a case
var _home: bool = true


func _ready() -> void:
	Session.state_changed.connect(func(n: Session.State, _old: Session.State) -> void:
		if not OS.get_cmdline_user_args().has("--autotest") or not Net.is_host() or _o() == null or _o().get_node_or_null("DeskItems") == null:
			return
		if n == Session.State.VOTE:  # somebody has walked off with everything
			for t: DeskToy in _items().toys:
				if t.owner_id != 0 and t.holder_id == 0:
					t.host_drop_at(Vector3(randf_range(-3, 3), 0.6, 4.5), Vector3.ZERO)
					_moved += 1
		elif n == Session.State.BRIEFING:
			await _wait(0.2)
			_home = _home and _all_home())


func _all_home() -> bool:
	return _items().toys.all(func(t: DeskToy) -> bool:
		return t.owner_id == 0 or (not t.parked and t.global_position.distance_to(_items().home_of(t).origin) < 0.02))


## Rules that need no second player.
func rules() -> Dictionary:
	var out := {}
	out["p28_junk_files_are_cleaned"] = AgentFile.clean("junk") == AgentFile.DEFAULT and AgentFile.clean(null) == AgentFile.DEFAULT
	var odd := AgentFile.clean({"emotes": [8, 8, 99], "desk": [-1, 4, 4], "yes": ["  [b]HI[/b]\n<x>\u202e  ", 7, "Z".repeat(200)], "yes_pick": 9, "no": "x", "no_pick": -3, "extra": "?"})
	out["p28_odd_files_are_cleaned"] = odd["emotes"][0] == 8 and _all_different(odd["emotes"]) and odd["desk"] == [-1, 4, -1] and odd["yes"] == ["bHI/b x", "FINE, I GUESS", "Z".repeat(24)] \
		and odd["yes_pick"] == 2 and odd["no"] == AgentFile.WORDS["no"] and odd["no_pick"] == 0 and not odd.has("extra") and AgentFile.clean(odd) == odd
	out["p28_files_survive_json"] = AgentFile.clean(JSON.parse_string(JSON.stringify(odd))) == odd
	out["p28_slots_swap"] = AgentFile.put([0, 1, 2], 0, 2) == [2, 1, 0] and AgentFile.put([0, 1, 2], 1, 7) == [0, 7, 2] and AgentFile.put([-1, 1, 2], 1, -1) == [-1, -1, 2]
	var hello := JSON.stringify(Net._hello().merged({"file": odd.merged({"yes": ["\u6f22".repeat(24), "\u6f22".repeat(24), "\u6f22".repeat(24)], "no": ["\u6f22".repeat(24), "\u6f22".repeat(24), "\u6f22".repeat(24)]}, true)}, true))
	out["p28_the_longest_words_fit_the_hello"] = hello.to_utf8_buffer().size() < 4096
	out["p28_everything_has_its_art_and_sound"] = Emotes.LIST.size() == 9 and Emotes.ICONS.size() == 9 and DeskToy.LIST.size() == 9 \
		and Emotes.LIST.all(func(e: Array) -> bool: return e[2] in CharacterLook.CLIPS and (e[4] as Array).all(func(x: Array) -> bool: return ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % x[1]))) \
		and Emotes.ICONS.all(func(n: String) -> bool: return Icons.EMOTES.has(n)) and DeskToy.LIST.all(func(t: Array) -> bool: return ResourceLoader.exists("res://assets/models/props/%s.glb" % t[2]))
	# Evidence lands on the right of a desk (Office._drop_at_desk, the desk spots), a parcel in the middle.
	out["p28_desk_spots_are_clear_of_evidence"] = DeskItems.SPOTS.all(func(at: Array) -> bool:
		return [Vector3(0.42, 0, 0.2), Vector3(0.35, 0, 0.05)].all(func(e: Vector3) -> bool:
			return (at[0] as Vector3).y > 1.2 or Vector2(at[0].x - e.x, at[0].z - e.z).length() > 0.4))
	out["p28_every_desk_has_a_plate"] = DeskItems.DESKS.all(func(d: String) -> bool: return _items().plates.has(d) and _o().get_node_or_null(d + "/RolePlate") != null)
	var before: Dictionary = (Net.players[1]["file"] as Dictionary).duplicate(true)
	Net.host_file(1, {"yes": ["rude", "rude", "rude"], "emotes": [5, 6, 7]})
	var wrote := Net.wrote_something(1)
	Net.host_hush(1)
	Net.host_file(1, {"yes": ["ruder", "ruder", "ruder"], "emotes": [5, 6, 7]})
	out["p28_host_can_take_stickers_down"] = wrote and not Net.wrote_something(1) and AgentFile.sticker(1, true) == "LET'S GO" and Net.players[1]["file"]["emotes"] == [5, 6, 7]
	Net._hushed.clear()
	Net.host_file(1, before)
	# P16-04: a resumed case knows what stood on their desk, and an old save doesn't.
	var a := Net.host_hold_seat("nobody-1", {"name": "Old", "color": 3, "cosmetics": {}, "file": {"desk": [8, 7, 6]}})
	var b := Net.host_hold_seat("nobody-2", {"name": "Older", "color": 4, "cosmetics": {}})
	out["p28_a_held_seat_keeps_its_file"] = AgentFile.of(a)["desk"] == [8, 7, 6] and Net.away[b]["file"] == AgentFile.DEFAULT
	Net.host_release_seats([a, b])
	out["p28_things_go_home_at_case_start"] = _moved > 0 and _home
	if not _em().five_changed.is_connected(_answer):
		_em().five_changed.connect(_answer)
	return out


func _all_different(list: Array) -> bool:
	return list.all(func(v: Variant) -> bool: return list.count(v) == 1)


## The host answers everybody's first high five and leaves the second one hanging.
func _answer() -> void:
	for from: int in _em().fives.keys():
		if _em().fives[from] == 1 and not _fived.has(from):
			_fived[from] = true
			await _wait(0.3)
			_em().host_five(1, from)


## During a case, with something in hand.
func host_run() -> Dictionary:
	var out := {}
	var em := _em()
	var p := Player.find(get_tree(), 1)
	var prop := _o().get_node("Props/Stapler") as Prop
	p.request_release(Vector3.DOWN, false)
	prop.host_interact(p)
	await _wait(0.2)
	var at := p.global_position
	var left := _d().time_left()
	var ok := em.host_emote(1, 0)
	var again := em.host_emote(1, 1)
	await _wait(0.5)
	out["p28_emotes_during_a_case"] = ok and p.is_emoting() and p.get("_own_hands") != null
	out["p28_emotes_have_a_cooldown"] = not again
	out["p28_an_emote_never_moves_or_drops"] = prop.holder_id == 1 and p.global_position.distance_to(at) < 0.02
	out["p28_an_emote_costs_no_case_time"] = absf(left - _d().time_left() - 0.5) < 0.4
	p.stop_emote()
	await _wait(0.05)
	out["p28_an_emote_can_be_cut_short"] = not p.is_emoting() and prop.holder_id == 1
	out["p28_no_such_emote"] = not em.host_emote(1, 3) and not em.host_emote(1, -1) and not em.host_emote(12345, 0)
	p.request_release(Vector3.DOWN, false)
	var roles := _d().roles
	out["p28_everyone_with_a_role_has_one_desk"] = roles.keys().all(func(id: int) -> bool: return (roles[id] as Array).is_empty() or (_items().seats.values().count(id) == 1 \
		and (roles[id] as Array).any(func(r: String) -> bool: return Roles.DESKS[r] == _items().seats.find_key(id)))) and _all_home()
	return out


## A client in the lobby.
func client_run() -> Dictionary:
	var out := {}
	var d := _d()
	var me := multiplayer.get_unique_id()
	var p := Player.find(get_tree(), me)
	var before: Dictionary = (Net.players[me]["file"] as Dictionary).duplicate(true)
	for i: int in 12:  # quicker than anybody needs: only the last one has to stick
		d.request_file.rpc_id(1, {"yes": ["TRY %d" % i, "[color=red]two\nlines", "X".repeat(99)], "yes_pick": 0, "emotes": [8, 0, 3], "desk": [5, 7, 8]})
	await _wait(1.0)
	var file: Dictionary = Net.players[me]["file"]
	out["p28_file_reaches_everyone_clean"] = file["yes"] == ["TRY 11", "color=redtwo lines", "X".repeat(24)] and file["emotes"] == [8, 0, 3] and file["desk"] == [5, 7, 8]
	# My desk.
	var role: String = Roles.ALL[Net.color_index(me) % 4]
	if d.claims.get(me, "") != role:
		d.request_claim.rpc_id(1, role)
		await _wait(0.8)
	var desk: String = Roles.DESKS[role]
	var mine: Array = _items().toys.filter(func(t: DeskToy) -> bool: return t.owner_id == me and not t.parked)
	var node := _o().get_node(desk) as Node3D
	var kinds := mine.map(func(t: DeskToy) -> int: return t.kind)
	kinds.sort()
	var alone := d.claims.values().count(role) == 1
	out["p28_my_things_stand_on_my_desk"] = not alone or (_items().owner_of(desk) == me and (_items().plates[desk] as NamePlate).visible and kinds == [5, 7, 8] \
		and mine.all(func(t: DeskToy) -> bool: return node.to_local(t.global_position).length() < 1.7 and t.visible))
	if alone and mine.size() == 3:
		var t: DeskToy = mine[0]
		var home := t.global_position
		p.global_position = node.to_global(Vector3(-0.6, 0, 1.0)) * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
		await _wait(0.5)
		out["p28_it_says_whose_it_is"] = t.get_prompt(p).ends_with("(yours)") and t.get_prompt(Player.find(get_tree(), 1)).contains("Property of " + Net.display_name(me))
		p.request_interact.rpc_id(1, t.get_path())
		await _wait(0.5)
		out["p28_i_can_carry_it"] = t.holder_id == me
		p.request_release.rpc_id(1, Vector3(-1, 0.2, 0.4).normalized(), true)
		await _wait(1.2)
		var gone := t.global_position.distance_to(home) > 0.4
		p.request_interact.rpc_id(1, (_items().plates[desk] as NamePlate).get_path())
		await _wait(0.8)
		out["p28_the_nameplate_calls_it_back"] = gone and t.global_position.distance_to(home) < 0.03
	# Emotes, seen from here.
	var em := _em()
	var at := p.global_position
	em.request_emote.rpc_id(1, 0)
	await _wait(0.5)
	out["p28_my_emote_plays"] = p.is_emoting() and (p.get("_emote") as Player.Emote).clip == "Emote_Dance" and p.global_position.distance_to(at) < 0.02
	p.stop_emote()
	await _wait(1.4)
	out["p28_moving_on_ends_it"] = not p.is_emoting()
	var host := Player.find(get_tree(), 1)
	p.global_position = host.global_position + Vector3.FORWARD.rotated(Vector3.UP, 1.3 * Net.color_index(me)) * 1.2
	at = p.global_position
	await _wait(0.5)
	em.request_five.rpc_id(1, 1)
	await _wait(0.75)
	out["p28_high_five_lands"] = (p.get("_emote") as Player.Emote).clip == "Emote_Slap" and not em.fives.has(me)
	await _wait(1.6)
	em.request_five.rpc_id(1, 1)
	await _wait(0.6)
	out["p28_a_hand_stays_up"] = em.fives.get(me, 0) == 1 and (p.get("_emote") as Player.Emote).clip == "Emote_Five"
	await _wait(Emotes.FIVE_S)
	out["p28_left_hanging"] = not em.fives.has(me) and (p.get("_emote") as Player.Emote).clip == "Emote_Hanging"
	# Somebody else's words, switched off here.
	var said := AgentFile.sticker(me, true)
	var was := Settings.on("custom_text")
	Settings._values["custom_text"] = false
	out["p28_custom_words_can_be_switched_off"] = said == "TRY 11" and AgentFile.hushed(1) and AgentFile.sticker(1, true) in AgentFile.WORDS["yes"] and not AgentFile.hushed(me)
	Settings._values["custom_text"] = was
	d.request_file.rpc_id(1, before)
	await _wait(0.4)
	return out


## A late joiner in the middle of a case: sees it all, says nothing.
func ghost_run() -> Dictionary:
	var me := multiplayer.get_unique_id()
	var out := {}
	var living: Array = _d().roles.keys()
	out["p28_ghost_sees_files_and_desks"] = Net.players.values().all(func(p: Dictionary) -> bool: return AgentFile.clean(p.get("file")) == p.get("file")) \
		and living.all(func(id: int) -> bool: return _items().seats.values().count(id) == 1) and not me in _items().seats.values() \
		and _items().toys.filter(func(t: DeskToy) -> bool: return not t.parked and t.owner_id in living and t.kind >= 0 and t.global_position.length() > 0.5).size() >= living.size()
	_em().request_emote.rpc_id(1, 0)
	_em().request_five.rpc_id(1, 1)
	_d().request_file.rpc_id(1, {"yes": ["BOO", "BOO", "BOO"]})
	await _wait(0.8)
	out["p28_ghosts_cant_emote_or_write"] = not Player.find(get_tree(), me).is_emoting() and not _em().fives.has(me) and AgentFile.sticker(me, true) != "BOO"
	return out


# --- pictures ------------------------------------------------------------------------------------

func shots(prefix: String, snap: Callable, only: String = "") -> void:
	if only in ["", "clips"] or only.begins_with("Emote_"):
		get_viewport().disable_3d = true
		var her := {"body": 1, "style": 1, "hat": 2, "face": 2, "neck": 2, "outfit": 1, "shoes": 1}
		for clip: String in CharacterLook.CLIPS.filter(func(c: String) -> bool: return c.begins_with(only if only.begins_with("Emote_") else "Emote_")):
			await get_parent().get("_p31").call("_strip", "%s_p28_%s.png" % [prefix, clip], her, clip)
		get_viewport().disable_3d = false
	if only == "icons":
		var out := Image.create(128 * 6, 256, false, Image.FORMAT_RGBA8)
		out.fill(Color(0.74, 0.68, 0.58))
		var names: Array = Icons.EMOTES.keys()
		for i: int in names.size():
			var img := Icons.emote(names[i]).get_image()
			img.convert(Image.FORMAT_RGBA8)
			out.blend_rect(img, Rect2i(0, 0, 128, 128), Vector2i(i % 6, i / 6) * 128)
		out.save_png(prefix + "_p28_icons.png")
	if only in ["", "ui"]:
		await _ui_shots(prefix, snap)
	if only in ["", "vote"]:
		await _vote_shots(prefix, snap)
	if only in ["", "room"]:
		await _room_shots(prefix, snap)
	if only == "hands":
		await _room_shots(prefix, snap, true)
	if only == "desks":
		for i: int in 4:
			_d().claims[i + 1] = Roles.ALL[i]
		_pretend_team()
		(_o().get_node("DeskItems") as DeskItems).host_arrange()
		await _wait(0.3)
		for t: DeskToy in (_o().get_node("DeskItems") as DeskItems).toys:
			print("P28 ", t.name, t.kind, " ", t.owner_id, t.parked, t.visible, t.global_position, t.looks[0].get_child_count(), t.looks[0].visible)
		var cam := Camera3D.new()
		_o().add_child(cam)
		cam.make_current()
		Player.find(get_tree(), 1).global_position = Vector3(3, 0.05, 5)
		(_o().get_node("HUD") as CanvasLayer).visible = false
		for n: String in ["LeadDesk", "ForensicBench", "IntelDesk", "FieldDesk", "OpenDesk"]:
			var desk := _o().get_node(n) as Node3D
			cam.fov = 40
			cam.global_position = desk.global_position + Vector3(0, 2.7, 0.35)
			cam.look_at(desk.global_position + Vector3(0, 0.8, 0), Vector3.FORWARD)
			await _wait(0.3)
			await snap.call("%s_p28_top_%s.png" % [prefix, n])
			cam.global_position = desk.global_position + Vector3(-0.75, 1.75, 1.35)
			cam.look_at(desk.global_position + Vector3(0, 0.9, 0))
			await _wait(0.3)
			await snap.call("%s_p28_front_%s.png" % [prefix, n])
		cam.queue_free()


const NAMES: Array[String] = ["Priya", "Big Dave", "Josephine", "Mo"]


## Four people on the roster, with only one of them really here.
func _pretend_team() -> void:
	for i: int in 4:
		var p: Dictionary = (Net.players[1] as Dictionary).duplicate(true)
		p["name"] = NAMES[i]
		p["color"] = i
		p["cosmetics"] = Closet.clean(P31Test.TEAM[i])
		p["file"] = AgentFile.clean({"desk": [[4, 2, 3], [0, 1, 7], [8, 5, 6], [6, 3, 2]][i], "yes": ["LET'S GO", "SNACKS FIRST THOUGH", "MY MOM SAID YES"], "yes_pick": i % 3})
		Net.players[i + 1] = p
	Net.roster_changed.emit()


func _forget_team() -> void:
	for i: int in 3:
		Net.players.erase(i + 2)
		_d().claims.erase(i + 2)
	Net.roster_changed.emit()


func _ui_shots(prefix: String, snap: Callable) -> void:
	var ui := _o().get_node("LobbyUI")
	Net.local_profile["file"] = AgentFile.DEFAULT.duplicate(true)
	ui.call("open_wardrobe")
	var w := ui.get("_wardrobe") as WardrobeUI
	for tab: String in ["emote0", "emote1", "yes", "no", "desk0", "desk1"]:
		w.show_tab(tab)
		await _wait(0.9)
		await snap.call("%s_p28_ui_%s.png" % [prefix, tab])
	w.close()


func _vote_shots(prefix: String, snap: Callable) -> void:
	_pretend_team()
	var ui := _o().get_node("LobbyUI")
	ui.call("_on_vote_started", {"summary": _d().catalog[1], "proposer_name": "Priya", "seconds": 30.0})
	var votes := {1: null, 2: true, 3: null, 4: null}
	ui.call("_on_vote_updated", votes)
	await _wait(0.6)
	await snap.call(prefix + "_p28_vote_a.png")
	ui.call("_on_vote_updated", {1: true, 2: true, 3: true, 4: null})
	await _wait(0.5)
	ui.call("_on_vote_updated", {1: true, 2: true, 3: true, 4: false})
	await _wait(0.6)
	await snap.call(prefix + "_p28_vote_b.png")
	ui.call("_on_vote_ended", "Mo declined.")
	_forget_team()


## Everybody at it in the office, then our own hands.
func _room_shots(prefix: String, snap: Callable, hands: bool = false) -> void:
	_pretend_team()
	var o := _o() as Node3D
	var me := Player.find(get_tree(), 1)
	me.request_release.rpc_id(1, Vector3.FORWARD, false)
	me.global_position = Vector3(0, 0.05, 1.4)
	me.set("_yaw", PI)
	me.set("_pitch", 0.0)
	var cast: Array[Player] = []
	for i: int in 3:
		var p := preload("res://scenes/player/player.tscn").instantiate() as Player
		p.name = str(i + 2)
		p.position = Vector3(1.3 - i * 1.3, 0.05, 3.9)
		o.get_node("Players").add_child(p)
		p.set("_yaw", 0.0)
		cast.append(p)
	var em := o.get_node("Emotes") as Emotes
	await _wait(0.8)
	for n: Node in o.find_children("*", "Npc", true, false):
		(n as Node3D).visible = false
	for set_no: int in (0 if hands else 3):
		for i: int in 3:
			var e: Array = Emotes.LIST[set_no * 3 + i]
			cast[i].play_emote(e[2], e[3], Emotes.ICONS[set_no * 3 + i], [])
		await _wait([0.55, 1.0, 1.0][set_no])
		await snap.call("%s_p28_room%d.png" % [prefix, set_no])
		await _wait(2.8)
	cast[1].global_position = Vector3(0, 0.05, 2.7)
	for c: Array in [["wave", 0, 0.7], ["shrug", 5, 0.8], ["guns", 3, 0.3], ["clap", 1, 0.55], ["dance", 8, 0.8]]:
		var e: Array = Emotes.LIST[c[1]]
		me.play_emote(e[2], e[3], Emotes.ICONS[c[1]], [])
		await _wait(c[2])
		await snap.call("%s_p28_own_%s.png" % [prefix, c[0]])
		await _wait(2.0)
	em._c_five(3, 1)
	await _wait(0.6)
	await snap.call(prefix + "_p28_five_a.png")
	em._c_slap(3, 1)
	await _wait(0.2)
	await snap.call(prefix + "_p28_five_b.png")
	await _wait(0.9)
	var wheel := o.get_node("CommsUI") as CommsUI
	wheel.set("_wheel_key", "emote")
	wheel.call("_fill_wheel")
	(wheel.get("_wheel") as Control).visible = true
	await _wait(0.4)
	await snap.call(prefix + "_p28_wheel.png")
	(wheel.get("_wheel") as Control).visible = false
	for p: Player in cast:
		p.queue_free()
	_forget_team()
