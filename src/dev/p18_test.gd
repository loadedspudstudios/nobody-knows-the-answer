class_name P18Test
extends Node
## Phase 18 checks inside the normal autotest: the 7 Break Room activities played for real by the host (including a
## 3-lap chair race and a paper ball through the air), the whiteboard, the client's side of it, and that all of it
## stops when a case starts. Also the --p18_shots screenshots.

var _client: Dictionary = {}  # peer -> its own report


func _office() -> Node:
	return get_tree().current_scene


func _hub() -> BreakGames:
	return _office().get_node("BreakGames") as BreakGames


func _ui() -> BreakUI:
	return _office().get_node("BreakUI") as BreakUI


func _me() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not done.call() and Time.get_ticks_msec() < end:
		await get_tree().physics_frame
	return done.call()


func _stand(at: Vector3, look: Vector3) -> void:
	var p := _me()
	var room := _hub().room
	p.global_position = room.to_global(at)
	var d := room.to_global(look) - (p.global_position + Vector3.UP * Player.EYE_HEIGHT)
	p.velocity = Vector3.ZERO
	p.set("_yaw", atan2(-d.x, -d.z))
	p.set("_pitch", atan2(d.y, Vector2(d.x, d.z).length()))


func _score(game: String, who: int = 1) -> float:
	for r: Dictionary in _hub().scores.get(game, []):
		if r["tag"] == Net.players[who]["tag"]:
			return r["score"]
	return -1.0


func host_run() -> Dictionary:
	var out := {}
	_rules(out)
	var clients: Array = Net.players.keys().filter(func(p: int) -> bool: return p != 1)
	_go.rpc()
	await _hoops(out)
	await _planes(out)
	await _darts(out)
	await _coffee(out)
	await _filing(out)
	await _copier_and_snacks(out)
	if not clients.is_empty():
		await _until(func() -> bool: return _client.size() >= clients.size(), 15.0)
		await _together(out, clients[0])
	await _race(out, clients[0] if not clients.is_empty() else 0)
	for id: int in clients:
		var r: Dictionary = _client.get(id, {"no_report": false})
		for k: String in r:
			out["p18_%s_%d" % [k, id]] = r[k]
		out["p18_client_on_board_%d" % id] = _score("coffee", id) == 1.0
	out["p18_board_text"] = BreakGames.GAMES.keys().all(func(g: String) -> bool:
		return Net.display_name(1).left(11) in ((_hub().room._cells[g] as Label3D).text))
	out["p18_tonight_counts"] = int(_hub().tonight.get(Net.players[1]["tag"], {"n": 0})["n"]) == 7
	var a := Agency.load_or_new()
	out["p18_scores_saved"] = a.scores.size() == 7 and is_equal_approx(float(a.scores["planes"][0]["score"]), float(_hub().scores["planes"][0]["score"]))
	out["p18_bad_scores_cleaned"] = Agency._clean_scores({"hoops": [{"name": 5}, "x", {"name": "A", "score": 3}], "junk": [], "race": 7}) == {"hoops": [{"tag": "", "name": "A", "score": 3.0}]}
	for k: String in out:
		if not out[k]:
			print("[p18] FAILED ", k)
	return out


func _rules(out: Dictionary) -> void:
	out["p18_darts_scoring"] = DartsGame.score_at(Vector2.ZERO)["pts"] == 50 and DartsGame.score_at(Vector2(0, 0.05))["pts"] == 25 \
		and DartsGame.score_at(Vector2(0, 0.25))["pts"] == 60 and DartsGame.score_at(Vector2(0.4, 0))["pts"] == 12 \
		and DartsGame.score_at(Vector2(-0.15, 0))["pts"] == 11 and DartsGame.score_at(Vector2(0, 0.45))["pts"] == 0
	# One lap by coordinates: 12 sectors in order; cutting through the lounge doesn't count.
	var r := {"sector": 11}
	var laps := 0
	for i: int in 240:
		laps += int(RaceGame.advance(r, _on_track(i / 120.0 + 0.004)))
	out["p18_track_two_laps"] = laps == 2
	r = {"sector": 0}
	out["p18_no_shortcuts"] = not RaceGame.advance(r, Vector3(BreakRoom.TRACK_C.x, 0, BreakRoom.TRACK_C.y - 0.5)) and r["sector"] == 0
	var mixed := FilingGame.make_list(60)
	out["p18_filing_sheets_differ"] = mixed.size() == 60 and [0, 1, 2].all(func(c: int) -> bool: return mixed.slice(0, 24).filter(func(s: Array) -> bool: return s[1] == c).size() == 8)


## A point on the middle of the lane, `t` laps from the start line (room frame).
static func _on_track(t: float) -> Vector3:
	var mid := (BreakRoom.TRACK_IN + BreakRoom.TRACK_OUT) / 2.0
	var half := BreakRoom.TRACK_HALF
	var arc := PI * mid
	var s := fposmod(t, 1.0) * (4 * half + 2 * arc)
	var q: Vector2
	if s < half:
		q = Vector2(-mid, -s)
	elif s < half + arc:
		var a := (s - half) / mid
		q = Vector2(-cos(a) * mid, -half - sin(a) * mid)
	elif s < 3 * half + arc:
		q = Vector2(mid, -half + (s - half - arc))
	elif s < 3 * half + 2 * arc:
		var a := (s - 3 * half - arc) / mid
		q = Vector2(cos(a) * mid, half + sin(a) * mid)
	else:
		q = Vector2(-mid, half - (s - 3 * half - 2 * arc))
	return Vector3(BreakRoom.TRACK_C.x + q.x, 0.05, BreakRoom.TRACK_C.y + q.y)


# --- one activity at a time (host) ------------------------------------------------------------------

func _throw_ball(bin: int, from_z: float, short: float = 0.0) -> BreakProp:
	var g := _hub().game("hoops") as HoopsGame
	var target := BreakRoom.HOOP_BINS[bin]
	_stand(Vector3(target.x, 0.05, from_z), Vector3(target.x, 1.0, target.y))
	await _wait(0.15)
	g.host_use("Box", _me())
	var held: Array = g.balls.filter(func(b: BreakProp) -> bool: return b.holder_id == 1)
	if held.is_empty():
		return null
	var b := held[0] as BreakProp
	await get_tree().physics_frame
	# The arc that drops into the bin from wherever the hand is (the high one would hit the ceiling).
	var to := _hub().room.to_global(Vector3(target.x, 0.5, target.y + short)) - b.global_position
	var flat := Vector2(to.x, to.z).length()
	var reach := flat * 1.05  # the air takes a little back
	var v := Player.THROW_STRENGTH * b.strength
	var gr := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var root := sqrt(maxf(0.0, pow(v, 4) - gr * (gr * reach * reach + 2 * to.y * v * v)))
	var ang := atan((v * v - root) / (gr * reach))
	b.host_release(Vector3(to.x / flat * cos(ang), sin(ang), to.z / flat * cos(ang)), Player.THROW_STRENGTH)
	return b


func _hoops(out: Dictionary) -> void:
	var g := _hub().game("hoops") as HoopsGame
	for i: int in 3:
		var b := await _throw_ball(i, 0.1)
		await _until(func() -> bool: return b == null or b.thrower == 0, 5.0)
	out["p18_hoops_streak"] = _score("hoops") >= 3.0
	print("[p18] hoops best ", _score("hoops"), " of 6, streak ", g.streak)
	var miss := await _throw_ball(1, 0.1, 1.4)
	await _until(func() -> bool: return miss == null or miss.thrower == 0, 5.0)
	out["p18_hoops_miss_ends_streak"] = miss != null and not g.streak.has(1)
	var near := await _throw_ball(0, -1.4)
	await _wait(1.5)
	out["p18_hoops_line_counts"] = near != null and not g.streak.has(1)


func _planes(out: Dictionary) -> void:
	var g := _hub().game("planes") as PlanesGame
	var flew: Array[float] = []
	for design: int in 3:
		_stand(Vector3(1.5, 0.05, -0.7), Vector3(1.5, 2.4, -8.0))
		await _wait(0.15)
		g.host_use("Table", _me())
		await get_tree().process_frame
		out["p18_planes_ask_three"] = (_ui().question.get("options", []) as Array).size() == 3 and not _me().input_enabled
		_ui().answer(design)
		var held: Array = g.planes.filter(func(b: BreakProp) -> bool: return b.holder_id == 1)
		if held.is_empty():
			out["p18_planes_in_hand"] = false
			return
		var p := held[0] as BreakProp
		await _wait(0.1)
		_me().request_release((_me().global_basis * Vector3(0, 0.2, -1)).normalized(), true)
		await _until(func() -> bool: return p.thrower == 0, 13.0)
		flew.append(PlanesGame.flight_length(p.from, p.global_position))
	print("[p18] planes flew ", flew)
	out["p18_planes_all_fly"] = flew.all(func(m: float) -> bool: return m > 1.5)
	out["p18_planes_brick_is_a_brick"] = flew[2] < flew[0] and flew[2] < flew[1]
	out["p18_planes_record"] = _score("planes") >= flew.max() - 0.6


func _darts(out: Dictionary) -> void:
	var g := _hub().game("darts") as DartsGame
	var bull := Vector3(BreakRoom.DART_X, BreakRoom.DART_Y, BreakRoom.DART_Z)
	_stand(Vector3(BreakRoom.DART_LINE_X - 0.2, 0.05, BreakRoom.DART_Z), bull)
	await _wait(0.2)
	g.host_use("Board", _me())
	out["p18_darts_dart_in_hand"] = g.dart.holder_id == 1 and g.players.size() == 1
	await _wait(0.1)
	_me().request_release((bull + Vector3(0, 0.12, 0) - Vector3(BreakRoom.DART_LINE_X - 0.2, 0.05 + Player.EYE_HEIGHT, BreakRoom.DART_Z)).normalized().rotated(Vector3.UP, -PI / 2), true)
	await get_tree().process_frame
	out["p18_darts_hits_bull"] = not g.players.is_empty() and int(g.players[0]["left"]) == 251
	print("[p18] darts after one: ", g.players)
	g.host_drop(1)
	g.host_use("Board", _me())
	g.players[0]["left"] = 40
	g.players[0]["darts"] = 8
	await _wait(0.1)
	_me().request_release((bull + Vector3(0, 0.12, 0) - Vector3(BreakRoom.DART_LINE_X - 0.2, 0.05 + Player.EYE_HEIGHT, BreakRoom.DART_Z)).normalized().rotated(Vector3.UP, -PI / 2), true)
	await get_tree().process_frame
	out["p18_darts_win"] = g.players.is_empty() and _score("darts") == 9.0
	g.host_use("Board", _me())
	(_office().get_node("BreakGames") as BreakGames).game("darts").host_drop(1)
	out["p18_darts_leaving_ends_it"] = g.players.is_empty() and g.dart.parked


func _coffee(out: Dictionary) -> void:
	var g := _hub().game("coffee") as CoffeeGame
	g.host_use("Bar", _me())
	for i: int in 6:
		await get_tree().process_frame
		_right_step(g)
	out["p18_coffee_two_orders"] = _score("coffee") == 2.0
	await get_tree().process_frame
	var wrong := ((g.runs[1]["shuffle"] as Array).find(g.runs[1]["order"][0]) + 1) % 3 if g.runs.has(1) else 0
	_ui().answer(wrong)
	await get_tree().process_frame
	out["p18_coffee_mistake_ends"] = g.runs.is_empty() and not _ui().is_open() and _me().input_enabled


func _right_step(g: CoffeeGame) -> void:
	if g.runs.has(1):
		_ui().answer((g.runs[1]["shuffle"] as Array).find(g.runs[1]["order"][g.runs[1]["step"]]))


func _filing(out: Dictionary) -> void:
	var g := _hub().game("filing") as FilingGame
	g.host_use("Crimes", _me())
	_ui().answer(0)
	await get_tree().process_frame
	out["p18_filing_starts"] = not _ui().filing.is_empty()
	for i: int in 6:
		_ui().file_sheet(int(g.session["lists"][1][i][1]))
	_ui().file_sheet((int(g.session["lists"][1][6][1]) + 1) % 3)
	g.host_file(1, 2, 0)  # an old sheet again: ignored
	out["p18_filing_counts"] = int(g.session["points"][1]) == 5
	g.session["until_ms"] = 0
	await _wait(0.1)
	out["p18_filing_ends"] = g.session.is_empty() and _score("filing") == 5.0 and not _ui().is_open()


func _copier_and_snacks(out: Dictionary) -> void:
	var g := _hub().game("copier") as CopierGame
	_stand(Vector3(BreakRoom.COPIER_X, 0.05, 0.9), Vector3(BreakRoom.COPIER_X, 0.8, 2.0))
	await _wait(0.1)
	g.host_use("Copier", _me())
	await _wait(0.2)
	out["p18_copier_sits"] = _me().seat == g.seat and _me().global_position.y > 0.3
	_ui().answer(2)
	await _wait(CopierGame.SCAN_S + 0.4)
	out["p18_copier_prints"] = g.copies().size() == 1 and (g.copies()[0] as Sheet).data["pose"] == 2 and _me().seat == null
	await _wait(0.5)
	out["p18_copier_off_again"] = _me().global_position.y < 0.2 and _hub().room.contains_point(_me().global_position)
	var s := _hub().game("snacks") as SnackGame
	for i: int in 30:
		if s.snacks.any(func(x: BreakProp) -> bool: return not x.parked):
			break
		s.host_use("Machine", _me())
	await _wait(1.0)
	var got: Array = s.snacks.filter(func(x: BreakProp) -> bool: return not x.parked)
	out["p18_snack_drops_out"] = got.size() == 1 and _hub().room.to_local((got[0] as BreakProp).global_position).z < 1.5 and (got[0] as BreakProp).global_position.y < 0.3


## Two players: a shared filing round, and turns at the dartboard.
func _together(out: Dictionary, them: int) -> void:
	_join_in.rpc_id(them)
	await _wait(0.6)
	var other := Player.find(get_tree(), them)
	var filing := _hub().game("filing") as FilingGame
	filing.host_use("Crimes", _me())
	_ui().answer(FilingGame.Mode.COOP)
	await get_tree().process_frame
	var waiting: bool = not filing.session["running"]
	filing.host_use("Lunch", other)
	await get_tree().process_frame
	out["p18_filing_waits_for_partner"] = waiting and filing.session["running"]
	for i: int in 3:
		_ui().file_sheet(int(filing.session["lists"][1][i][1]))
	await _until(func() -> bool: return int(filing.session["next"][them]) == 6, 3.0)
	out["p18_filing_partner_files"] = int(filing.session["next"][them]) == 6 and int(filing.session["points"][1]) == 3
	filing.session["until_ms"] = 0
	await _wait(0.2)
	out["p18_filing_both_on_board"] = _score("filing", them) >= 0.0 and _score("filing") == 5.0
	var g := _hub().game("darts") as DartsGame
	var line := Vector3(BreakRoom.DART_LINE_X - 0.2, 0.05, BreakRoom.DART_Z)
	_stand(line, Vector3(BreakRoom.DART_X, BreakRoom.DART_Y, BreakRoom.DART_Z))
	await _wait(0.1)
	g.host_use("Board", _me())
	g.host_use("Board", other)
	var mine := 0
	while g.turn == 0 and mine < 5:
		if await _until(func() -> bool: return g.dart.holder_id == 1 or g.turn == 1, 3.0) and g.turn == 0:
			_me().request_release((_hub().room.global_basis * Vector3(1, 0.05, 0)).normalized(), true)
			mine += 1
		await _wait(0.1)
	out["p18_darts_three_then_next"] = mine == 3 and await _until(func() -> bool: return g.dart.holder_id == them, 3.0)
	g.host_drop(them)
	out["p18_darts_turn_passes_back"] = g.players.size() == 1 and g.turn == 0 and g.dart.holder_id != them
	g.host_drop(1)


func _race(out: Dictionary, them: int) -> void:
	var g := _hub().game("race") as RaceGame
	var room := _hub().room
	_stand(Vector3(3.2, 0.05, -4.9), Vector3(4.0, 1.0, -5.2))
	g.host_use("Start", _me())
	g.chairs[1].host_interact(_me())
	await _wait(0.1)
	out["p18_race_in_chair"] = _me().seat == g.chairs[1] and g.phase != RaceGame.Phase.IDLE
	if them != 0:
		_race_too.rpc_id(them)
		await _until(func() -> bool: return g.chairs[3].occupant_id == them, 3.0)
	g._until_ms = 0  # everyone is seated: no need to wait for the grid
	await _until(func() -> bool: return g.phase == RaceGame.Phase.GO, 5.0)
	if them != 0:
		var at_grid := Player.find(get_tree(), them).global_position.distance_to(g.chairs[1].home.origin)
		out["p18_race_second_on_grid"] = g.racers.size() == 2 and at_grid < 0.4
		if not out["p18_race_second_on_grid"]:
			print("[p18] race: %d racers, the second is %.2f m from their grid spot, chair 3 has %d" % [g.racers.size(), at_grid, g.chairs[3].occupant_id])
	var ball := room.get_node("Toys/HoopBall2") as Prop  # jammed on the far straight: chairs roll over it
	ball.global_position = room.to_global(_on_track(0.5)) + Vector3.UP * 0.1
	ball.freeze = true
	var rolled := false
	var end := Time.get_ticks_msec() + 60000
	while g.phase == RaceGame.Phase.GO and Time.get_ticks_msec() < end:
		var at := room.to_local(_me().global_position)
		var aim := room.to_global(_on_track(RaceGame.lane_pos(at).y + 0.055)) - _me().global_position
		# Lean into the turn: steer for the lane, and against sideways drift.
		var want := Vector3(aim.x, 0, aim.z).normalized() * 3.4 - Vector3(_me().velocity.x, 0, _me().velocity.z)
		_me().set("_yaw", atan2(-want.x, -want.z))
		_me().forced_input = Vector2(0, -1)
		await get_tree().physics_frame
		rolled = rolled or ball in _me().get_collision_exceptions()
	_me().forced_input = Vector2.ZERO
	ball.freeze = false
	out["p18_race_rolls_over_paper"] = rolled
	print("[p18] best lap ", _score("race"))
	out["p18_race_finishes_without_quitter"] = _score("race", them) < 0.0 if them != 0 else true
	out["p18_race_three_laps"] = _score("race") > 3.0 and g.phase == RaceGame.Phase.IDLE
	g.chairs[1].host_interact(_me())
	await _wait(0.2)
	out["p18_race_stands_up"] = _me().seat == null and room.contains_point(_me().global_position)
	_me().global_position = Vector3(0, 0.05, 4.5)
	await _wait(0.1)


# --- the clients' half ---------------------------------------------------------------------------------

@rpc("authority", "reliable")
func _go() -> void:
	var r := {}
	var me := _me()
	var before := me.global_position
	var bar := _hub().game("coffee").station
	me.request_interact.rpc_id(1, bar.get_path())  # from across the building: ignored
	await _wait(0.4)
	r["too_far_for_coffee"] = _ui().question.is_empty()
	_stand(Vector3(BreakRoom.COFFEE_X - 0.4 + Net.color_index(multiplayer.get_unique_id()) * 0.3, 0.05, 0.9), Vector3(BreakRoom.COFFEE_X, 1.0, 2.0))
	await _wait(0.5)
	var asked := 0
	for press: int in 3:  # the host can be a moment behind on where we stand; a person presses again
		me.request_interact.rpc_id(1, bar.get_path())
		if await _until(func() -> bool: return not _ui().question.is_empty(), 1.0):
			break
	for step: int in 3:
		if not await _until(func() -> bool: return not _ui().question.is_empty(), 3.0):
			break
		asked += 1
		var q := _ui().question
		# A person works it out from the words. So does the test: find the option whose words are in the order.
		var pick := 0
		for i: int in 3:
			var opt: int = (CoffeeGame.OPTIONS[step] as Array).find(q["options"][i])
			if (CoffeeGame.WORDS[step][opt] as Array).any(func(w: String) -> bool: return w in str(q["text"])):
				pick = i
		_ui().answer(pick)
	r["coffee_three_steps"] = asked == 3
	await _until(func() -> bool: return not _ui().question.is_empty(), 3.0)
	_ui().answer(-1)
	await _wait(0.5)
	r["answers_stay_on_host"] = (_hub().game("coffee") as CoffeeGame).runs.is_empty() and (_hub().game("filing") as FilingGame).session.is_empty()
	r["scores_arrive"] = _score("coffee", multiplayer.get_unique_id()) == 1.0
	me.global_position = before
	await _wait(0.2)
	_report.rpc_id(1, r)


## Host -> one client: come and play the two-player games.
@rpc("authority", "reliable")
func _join_in() -> void:
	_stand(Vector3(6.4, 0.05, -10.6), Vector3(5.2, 1.0, -11.5))
	_hub().game("filing").connect("began", func(_i: Dictionary) -> void:
		for i: int in 6:
			await get_tree().process_frame
			_ui().file_sheet(0), CONNECT_ONE_SHOT)


@rpc("authority", "reliable")
func _race_too() -> void:
	var g := _hub().game("race") as RaceGame
	var me := _me()
	me.global_position = g.chairs[3].global_position + _hub().room.global_basis * Vector3(0, 0.05, 1.0)
	await _wait(0.2)
	me.request_interact.rpc_id(1, g.chairs[3].get_path())
	await _until(func() -> bool: return g.phase == RaceGame.Phase.GO, 8.0)
	await _wait(1.5)
	me.request_interact.rpc_id(1, g.chairs[3].get_path())  # changed their mind
	await _wait(0.5)
	me.global_position = Vector3(1.5, 0.05, 4.5)


@rpc("any_peer", "reliable")
func _report(r: Dictionary) -> void:
	if multiplayer.is_server():
		_client[multiplayer.get_remote_sender_id()] = r


## Called once a case is being investigated.
func during_case() -> Dictionary:
	var out := {}
	var toys: Array = get_tree().get_nodes_in_group("props").filter(func(n: Node) -> bool: return n is BreakProp and not n is DeskToy)
	out["p18_toys_away_in_case"] = toys.size() == 24 and toys.all(func(t: BreakProp) -> bool: return t.parked and t.holder_id == 0)
	out["p18_no_selfies_in_case"] = (_hub().game("copier") as CopierGame).copies().is_empty()
	var before := _hub().scores.duplicate(true)
	out["p18_no_scores_in_case"] = not _hub().host_score(1, "hoops", 9999.0) and _hub().scores == before
	_hub().game("coffee").station.host_interact(_me())
	out["p18_stations_closed_in_case"] = (_hub().game("coffee") as CoffeeGame).runs.is_empty() and "work hours" in _hub().game("coffee").station.get_prompt(_me())
	out["p18_locked_in_case"] = not _hub().room.host_may_open(_me()) and not _hub().room.door.open
	return out


# --- screenshots ------------------------------------------------------------------------------------------

func shots(prefix: String, snap: Callable) -> void:
	var hub := _hub()
	var room := hub.room
	_me().request_release(Vector3.FORWARD, false)
	room.door.host_set_open(true)
	hub._c_scores({"hoops": [{"name": "Josh", "score": 14.0}, {"name": "Dana", "score": 9.0}, {"name": "Marty", "score": 3.0}], "planes": [{"name": "Dana", "score": 11.4}, {"name": "Josh", "score": 9.8}],
		"race": [{"name": "Marty", "score": 5.82}, {"name": "Josh", "score": 6.04}, {"name": "Dana", "score": 7.7}], "darts": [{"name": "Josh", "score": 12.0}], "coffee": [{"name": "Dana", "score": 7.0}, {"name": "Josh", "score": 4.0}],
		"filing": [{"name": "Josh", "score": 23.0}], "copier": [{"name": "Marty", "score": 31.0}]}, {"a": {"name": "Josh", "n": 5}, "b": {"name": "Dana", "n": 3}, "c": {"name": "Marty", "n": 2}})
	await _wait(1.0)
	for v: Array in [["door", Vector3(0.7, 0.05, 0.0), Vector3(6.0, 0.9, -4.0)], ["far", Vector3(9.4, 0.05, -11.0), Vector3(3.0, 0.9, -3.0)],
			["service", Vector3(BreakRoom.WARDROBE_X, 0.05, -1.4), Vector3(BreakRoom.WARDROBE_X, 1.2, 2.3)], ["board", Vector3(BreakRoom.BOARD_X, 0.05, 0.2), Vector3(BreakRoom.BOARD_X, 1.7, 2.3)],
			["hoops", Vector3(9.1, 0.05, 0.3), Vector3(9.3, 0.6, -4.0)], ["darts", Vector3(7.3, 0.05, -10.2), Vector3(10.0, 1.6, -10.0)],
			["filing", Vector3(5.2, 0.05, -9.4), Vector3(5.2, 1.2, -11.7)], ["runway", Vector3(1.4, 0.05, -0.4), Vector3(1.3, 0.8, -8.0)],
			["track", Vector3(2.9, 0.05, -2.0), Vector3(3.6, 0.7, -7.0)], ["lounge", Vector3(5.2, 0.05, -2.6), Vector3(5.3, 0.6, -7.0)],
			["copier", Vector3(BreakRoom.COPIER_X + 0.1, 0.05, 0.4), Vector3(BreakRoom.COPIER_X, 0.8, 2.3)]]:
		_stand(v[1], v[2])
		await _wait(0.5)
		await snap.call("%s_p18_%s.png" % [prefix, v[0]])
	# In the hand and on the screen.
	_stand(Vector3(1.5, 0.05, -0.7), Vector3(1.5, 1.4, -8.0))
	(hub.game("planes") as PlanesGame).host_use("", _me())
	await _wait(0.4)
	await snap.call("%s_p18_ui_ask.png" % prefix)
	_ui().answer(0)
	await _wait(0.5)
	await snap.call("%s_p18_plane_held.png" % prefix)
	_me().request_release(_me().aim_direction() + Vector3.UP * 0.2, true)
	await _wait(0.35)
	await snap.call("%s_p18_plane_flying.png" % prefix)
	_stand(Vector3(BreakRoom.DART_LINE_X - 0.2, 0.05, BreakRoom.DART_Z), Vector3(BreakRoom.DART_X, 1.7, BreakRoom.DART_Z))
	await _wait(1.0)
	var darts := hub.game("darts") as DartsGame
	darts.host_use("", _me())
	for i: int in 2:
		await _wait(1.1)
		_me().request_release(_me().aim_direction() + Vector3(0.02, 0.05, 0.05 * i), true)
	await _wait(0.8)
	await snap.call("%s_p18_darts_play.png" % prefix)
	darts.host_drop(1)
	hub.game("coffee").host_use("", _me())
	await _wait(0.4)
	await snap.call("%s_p18_ui_coffee.png" % prefix)
	_ui().answer(-1)
	var filing := hub.game("filing") as FilingGame
	filing.host_use("", _me())
	_ui().answer(0)
	await _wait(1.8)
	await snap.call("%s_p18_ui_filing.png" % prefix)
	filing.host_drop(1)
	await _wait(0.2)
	var race := hub.game("race") as RaceGame
	race.host_use("", _me())
	race.chairs[2].host_interact(_me())
	race._until_ms = 0
	await _wait(1.3)
	await snap.call("%s_p18_race.png" % prefix)
	race.host_stop()
	var copier := hub.game("copier") as CopierGame
	_stand(Vector3(BreakRoom.COPIER_X, 0.05, 0.9), Vector3(BreakRoom.COPIER_X, 0.8, 2.0))
	await _wait(0.2)
	for pose: int in 3:
		copier.host_use("", _me())
		await _wait(0.2)
		_ui().answer(pose)
		await _wait(CopierGame.SCAN_S + 0.4)
	for i: int in copier.copies().size():
		var tex := await SheetRenderer.render(self, (copier.copies()[i] as Sheet).data)
		tex.get_image().save_png("%s_p18_print%d.png" % [prefix, i])
	for i: int in copier.copies().size():
		var s := copier.copies()[i] as Sheet
		s.freeze = true
		s.global_position = room.to_global(Vector3(BreakRoom.COPIER_X - 0.45 + i * 0.26, 1.35, 1.9))
		s.global_rotation = Vector3(PI / 2, room.global_rotation.y + PI, 0) + Vector3(0, PI, PI)
	_stand(Vector3(BreakRoom.COPIER_X - 0.2, 0.05, 1.3), Vector3(BreakRoom.COPIER_X - 0.19, 1.35, 1.9))
	await _wait(1.5)
	await snap.call("%s_p18_selfies.png" % prefix)
	copier.host_stop()
	# The bigger role rooms, from the door and from the far corner.
	for n: Node in get_tree().get_nodes_in_group("side_rooms"):
		var r := n as SideRoom
		if r.id == "break":
			continue
		r.door.host_set_open(true)
		await _wait(0.9)
		for v: Array in [["", Vector3(0.6, 0.05, -1.7), Vector3(5.5, 0.9, 1.2)], ["_back", Vector3(6.9, 0.05, 1.2 if r.id != "archive" else 2.2), Vector3(1.0, 0.9, -1.0)]]:
			var p := _me()
			p.global_position = r.to_global(v[1])
			var d := r.to_global(v[2]) - (p.global_position + Vector3.UP * Player.EYE_HEIGHT)
			p.set("_yaw", atan2(-d.x, -d.z))
			p.set("_pitch", atan2(d.y, Vector2(d.x, d.z).length()))
			await _wait(0.6)
			await snap.call("%s_p18_room_%s%s.png" % [prefix, r.id, v[0]])
	_me().global_position = Vector3(-5.6, 0.05, 2.6)
	_me().set("_yaw", PI + 0.25)
	_me().set("_pitch", -0.05)
	await _wait(0.6)
	await snap.call("%s_p18_office_door.png" % prefix)
