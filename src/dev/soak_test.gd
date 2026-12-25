class_name SoakTest
extends Node
## P16-07: the bad-connection test. Driven by tools/net_soak.py, which runs every client through a lossy UDP proxy and
## kills, unplugs and restarts processes when the host prints a "SOAK <verb> <who>" line.
##   --soak=reconnect  a killed client and an unplugged client get everything back; a role is handed over; kick, lock,
##                     password and size work
##   --soak=crash      the host is killed mid-case and resumes (relaunched with --resume), then 3 cases back to back

const LIMIT_S: float = 150.0

var _part: String = ""
var _checks: Dictionary = {}
var _replies: Dictionary = {}  # "tag:pid" -> report
var _tag: int = 0
var _start_ms: int = 0
var _me: String = ""
var _outs: int = 0


func begin(args: Dictionary) -> void:
	_part = str(args["soak"])
	_me = str(args.get("pid", "host"))
	_start_ms = Time.get_ticks_msec()
	if args.has("host"):
		_host.call_deferred(args.has("resume"))
	else:
		_client.call_deferred()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(what: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await _wait(0.05)
	return what.call()


func _say(line: String) -> void:
	print("[%5.1fs] SOAK %s" % [(Time.get_ticks_msec() - _start_ms) / 1000.0, line])


func _office() -> Node:
	var s := get_tree().current_scene
	return s if s and s.name == "Office" else null


func _node(n: String) -> Node:
	return _office().get_node(n)


func _check(n: String, ok: bool, detail: Variant = "") -> void:
	_checks[n] = ok
	_say("check %s: %s%s" % [n, ok, "" if ok else "  <<<< %s" % str(detail)])


# --- clients ------------------------------------------------------------------------------------

func _client() -> void:
	## A patient teammate: says yes to every vote, and walks back in whenever the connection dies.
	var wired: Node = null
	var out := [false]
	Net.session_ended.connect(func(reason: String) -> void:
		out[0] = true
		if not Net.lost_connection:
			_outs += 1
			print("SOAKCLIENT %s out: %s" % [_me, reason]))
	while (Time.get_ticks_msec() - _start_ms) / 1000.0 < LIMIT_S:
		await _wait(0.1)
		var o := _office()
		if o and not out[0] and (not is_instance_valid(wired) or o != wired):
			wired = o
			var d := o.get_node("Director") as Director
			d.vote_started.connect(func(_i: Dictionary) -> void: d.request_vote.rpc_id(1, true))
			d.reveal_started.connect(func(_p: Array, _s: float, skip: bool) -> void: if skip: d.request_skip.rpc_id(1))
			d.results_shown.connect(func(_r: Dictionary) -> void: if _part == "crash": d.request_continue.rpc_id(1))
		if o == null and out[0] and Net.mode == Net.Mode.NONE:
			out[0] = false
			if _outs >= 2:
				get_tree().quit()
				return
			Net.mode = Net.Mode.JOIN
			get_tree().change_scene_to_file("res://scenes/office/office.tscn")
	get_tree().quit()


@rpc("authority", "reliable")
func _ask(tag: int) -> void:
	_answer.rpc_id(1, tag, _me, _state())


@rpc("any_peer", "reliable")
func _answer(tag: int, who: String, report: Dictionary) -> void:
	_replies["%d:%s" % [tag, who]] = report


@rpc("authority", "reliable")
func _quit() -> void:
	get_tree().quit()


func _state() -> Dictionary:
	## Everything this machine knows about the case, as the player would see it.
	var inv := _node("Investigation") as Investigation
	var d := _node("Director") as Director
	var board := _node("InvestigationBoard") as InvestigationBoard
	var leads := _node("Leads") as Leads
	var games := _node("MiniGames") as MiniGames
	var ids := func(list: Array) -> Array:
		var out: Array = list.map(func(x: Dictionary) -> String: return str(x["id"]))
		out.sort()
		return out
	var bodies := {}
	for e: Dictionary in inv.evidence:
		bodies[e["id"]] = [e["role"], e["body"], e.keys()]
	var digs := {}
	for id: String in inv.dig_state:
		digs[id] = [inv.dig_state[id]["replies"], inv.dig_state[id]["done"]]
	return {
		"roles": d.my_roles().duplicate(), "ghost": d.is_ghost(multiplayer.get_unique_id()), "evidence": ids.call(inv.evidence), "bodies": bodies,
		"digs": ids.call(inv.digs), "dig_state": digs, "leads": ids.call(leads.my_leads), "slips": ids.call(leads.my_slips),
		"options": inv.accusation_options.size(), "paper": inv.paper.duplicate(), "board": board.state_hash(), "items": board.items.size(),
		"compares": inv.compares.duplicate(true), "labs": inv.labs.keys(), "paused": d.clock_paused, "clock": d.clock_left,
		"sheets": get_tree().get_nodes_in_group("sheets").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size(),
		"file": AgentFile.of(multiplayer.get_unique_id()), "desk": _my_desk(),  # P28
		"manual": games.manual, "strikes": [games.strikes, d.clock_rate], "games": _my_games(games),  # P33
		"wait": d.wait_note, "cases": d._cases.size() + d._current.size(), "pid_leak": JSON.stringify([Net.players, Net.away]).contains("pid"),
	}


func _my_games(games: MiniGames) -> Array:
	var out := games.games.map(func(g: Dictionary) -> Array: return [g["id"], g["try"], g["seen"], g["done"]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]) < str(b[0]))  # they arrive in the order they opened
	return out


func _my_desk() -> Array:
	var items := _node("DeskItems") as DeskItems
	var me := multiplayer.get_unique_id()
	var kinds := items.toys.filter(func(t: DeskToy) -> bool: return t.owner_id == me and not t.parked).map(func(t: DeskToy) -> int: return t.kind)
	kinds.sort()
	return [items.seats.find_key(me), kinds]


@rpc("authority", "reliable")
func _poke() -> void:
	## Use one of your own digs and compare a print, through the real client path.
	var inv := _node("Investigation") as Investigation
	for g: Dictionary in inv.digs:
		if not MiniGames.KIND_OF.has(g["action"]):  # P33: those are answered at MiniGames
			inv.request_dig.rpc_id(1, str(g["id"]), 0)
			break
	for e: Dictionary in inv.evidence:
		if e["tool"] == "print_compare":
			inv.request_compare.rpc_id(1, str(e["id"]), 1)
		if e["kind"] == "lab":
			inv.request_lab.rpc_id(1, str(e["id"]))


@rpc("authority", "reliable")
func _scribble(iids: Array) -> void:
	## Everybody drags, strings and writes on the same things at the same time.
	var board := _node("InvestigationBoard") as InvestigationBoard
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	if me:
		me.global_position = Vector3(-2.0 + Net.color_index(me.peer_id), 0.05, -4.0)
	await _wait(0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = _me.hash()
	for i: int in 10:
		var iid: String = iids[rng.randi_range(0, iids.size() - 1)]
		var other: String = iids[rng.randi_range(0, iids.size() - 1)]
		for k: int in 4:
			board.request_move.rpc_id(1, iid, Vector2(rng.randf_range(-4, 4), rng.randf_range(-0.6, 0.6)), k == 3)
			await _wait(0.03)
		board.request_string.rpc_id(1, iid, other, InvestigationBoard.STRING_TYPES[i % 3])
		board.request_note.rpc_id(1, "", Vector2(rng.randf_range(-4, 4), 0.3), "%s %d" % [_me, i])


# --- host -----------------------------------------------------------------------------------------

func _host(resumed: bool) -> void:
	await _until(func() -> bool: return _office() != null and Net.is_host(), 20.0)
	_watchdog()
	if _part == "reconnect":
		await _reconnect()
	elif not resumed:
		await _crash()
		return  # net_soak.py kills this process
	else:
		await _resumed()
	var ok: bool = not _checks.values().has(false)
	print("SOAKRESULT %s %s (%d checks)" % [_part, "PASS" if ok else "FAIL", _checks.size()])
	_quit.rpc()
	await _wait(1.0)
	get_tree().quit(0 if ok else 1)


func _watchdog() -> void:
	await _wait(LIMIT_S)
	print("SOAKRESULT %s FAIL (timed out)" % _part)
	get_tree().quit(1)


func _peer(pid: String) -> int:
	return Net.peer_of(pid)


func _report_of(pid: String) -> Dictionary:
	_tag += 1
	var key := "%d:%s" % [_tag, pid]
	_ask.rpc_id(_peer(pid), _tag)
	await _until(func() -> bool: return _replies.has(key), 6.0)
	return _replies.get(key, {})


## The bad line loses packets and sends them again, so the last things (toys on the desk) can take a few seconds.
func _report_like(want: Dictionary, pid: String) -> Dictionary:
	var got: Dictionary = await _report_of(pid)
	for i: int in 5:
		var diff := _same(want, got, KEPT)
		if diff == "":
			break
		print("[soak] %s is not back yet after %d s: %s" % [pid, i, diff.left(90)])
		await _wait(1.0)
		got = await _report_of(pid)
	return got


func _start_case(id: String) -> bool:
	var d := _node("Director") as Director
	d.request_propose(id)
	var ok: bool = await _until(func() -> bool:
		if Session.state == Session.State.REVEAL:
			d.request_skip()
		return Session.state == Session.State.INVESTIGATION, 25.0)
	d._deadline_ms = Time.get_ticks_msec() + 300000
	d._c_clock.rpc(300.0, false, 0.0, 1.0)
	return ok


func _dress_case() -> void:
	## Give everybody something to lose: earned evidence, a used dig, leads, a slip, a worked board.
	var inv := _node("Investigation") as Investigation
	var d := _node("Director") as Director
	var leads := _node("Leads") as Leads
	leads._activity().idle_tick.disconnect(leads._on_idle)  # no extra leads between two reports
	for role: String in Roles.ALL:
		for e: Dictionary in d._current["evidence"]:
			if e["role"] == role and e.get("hidden", false):
				inv._unlock(e["id"], false)
				break
	for pid: String in ["bob", "carol", "dave"]:
		_poke.rpc_id(_peer(pid))
		leads.host_give_lead(_peer(pid))
		leads.host_slip(1, (d.roles[_peer(pid)] as Array)[0], 0, "s0")
	await _wait(1.5)
	var games := _node("MiniGames") as MiniGames
	for id: String in games._games:  # P33: an answered game leaves a dig state behind too
		if games.is_on(id) and not games._games[id].has("job") and not games._games[id]["done"]:
			games._games[id]["done"] = true
			inv.host_game_over(id, true)
			games._push(id)
	games.host_strike("somebody dropped a tray")  # P33
	(_node("Interrogation") as Interrogation)._c_public.rpc(1, true, 3)
	(_node("Cctv") as Cctv)._c_public.rpc(true, false)
	var board := inv.board_node()
	var ids: Array = []
	for i: int in 4:
		var e: Dictionary = d._current["evidence"][i]
		ids.append(board._add_item(_peer("bob") if i % 2 else 1, inv._sheet_data(e, false), Vector2(-3.0 + i * 1.5, 0.3)))
	board.host_string(1, ids[0], ids[1], "supports")
	await _wait(1.0)


func _only_their_roles(r: Dictionary, roles: Array) -> bool:
	var ok := not (r.get("bodies", {}) as Dictionary).is_empty()
	for eid: String in r.get("bodies", {}):
		var b: Array = r["bodies"][eid]
		ok = ok and b[0] in roles and not ("matches" in b[2] or "about" in b[2] or "hidden" in b[2] or "delay_s" in b[2])
	ok = ok and (r["manual"] as Array).is_empty() != (Roles.LEAD in roles)
	return ok and int(r["cases"]) == 0 and not r["pid_leak"] and (int(r["options"]) > 0) == (Roles.LEAD in roles)


func _same(a: Dictionary, b: Dictionary, keys: Array) -> String:
	for k: String in keys:
		if a.get(k) != b.get(k) or not a.has(k):
			return "%s: %s -> %s" % [k, a.get(k), b.get(k)]
	return ""


const KEPT: Array = ["roles", "ghost", "evidence", "bodies", "digs", "dig_state", "leads", "slips", "options", "paper", "board", "items", "compares", "labs", "sheets", "file", "desk", "manual", "strikes", "games"]


func _reconnect() -> void:
	var d := _node("Director") as Director
	var inv := _node("Investigation") as Investigation
	_check("four_players_through_a_bad_line", await _until(func() -> bool: return Net.players.size() == 4, 25.0), Net.players)
	_check("case_starts", await _start_case("case_01"))
	await _dress_case()
	# 1. A client is killed mid-case, carrying a sheet.
	var bob := _peer("bob")
	var roles: Array = (d.roles[bob] as Array).duplicate()
	var color := Net.color_index(bob)
	inv.spawn_sheet({"title": "CARRIED", "text": "", "kind": "statement", "stamp": "", "eid": "", "role": ""}, Vector3(0, 1.2, 2.0), Vector3.ZERO)
	var carried := Sheet.find_last(get_tree())
	carried.holder_id = bob
	await _wait(1.0)
	var before: Dictionary = await _report_of("bob")
	_check("report_before_drop", not before.is_empty() and not (before["evidence"] as Array).is_empty() and not (before["leads"] as Array).is_empty() and not (before["dig_state"] as Dictionary).is_empty(), before)
	_say("cut bob")
	_check("drop_noticed_and_role_held", await _until(func() -> bool: return Net.away.has(bob), 20.0) and d.roles.has(bob) and not d.is_ghost(bob))
	await _wait(0.4)
	var desk := _node(Roles.DESKS[roles[0]]) as Node3D
	_check("carried_sheet_on_their_desk", carried.holder_id == 0 and carried.global_position.distance_to(desk.global_position + Vector3(0, 0.8, 0)) < 0.8, carried.global_position)
	d.host_toggle_pause()
	var left := d.time_left()
	await _wait(1.0)
	_check("clock_pauses", d.clock_paused and is_equal_approx(d.time_left(), left))
	_say("stranger mallory")  # net_soak.py checks that mallory was told the office is full
	await _wait(3.0)
	_check("held_seat_keeps_strangers_out", Net.players.size() == 3)
	_say("back bob")
	_check("bob_returns", await _until(func() -> bool: return _peer("bob") != 0, 20.0))
	await _wait(1.5)
	var after := await _report_like(before, "bob")
	var diff := _same(before, after, KEPT)
	_check("bob_got_everything_back", diff == "", diff)
	_check("bob_only_got_his_own", _only_their_roles(after, roles), after)
	_check("bob_kept_his_colour", Net.color_index(_peer("bob")) == color)
	_check("clock_restarts_when_everyone_is_back", not d.clock_paused and not after["paused"])
	_check("one_pause_per_case", not d.can_pause() and d._pause_used)
	# 2. A pulled cable: the process lives, the line is dead for a while, and it finds its own way back.
	var carol_before: Dictionary = await _report_of("carol")
	var carol := _peer("carol")
	_say("pull carol")
	_check("pulled_cable_noticed", await _until(func() -> bool: return Net.away.has(carol), 20.0))
	_say("plug carol")
	_check("carol_returns", await _until(func() -> bool: return _peer("carol") != 0, 25.0))
	await _wait(1.5)
	diff = _same(carol_before, await _report_like(carol_before, "carol"), KEPT)
	_check("carol_got_everything_back", diff == "", diff)
	# 3. Dave never makes it back in time: his role goes to Bob, and Dave comes back as a ghost.
	var dave := _peer("dave")
	var dave_roles: Array = (d.roles[dave] as Array).duplicate()
	_say("cut dave")
	await _until(func() -> bool: return Net.away.has(dave), 20.0)
	_check("no_handover_during_the_hold", not d.host_hand_over(dave, _peer("bob")))
	Net.away[dave]["until_ms"] = 0
	var heir := "bob" if not Roles.LEAD in (d.roles[_peer("bob")] as Array) else "carol"
	_check("the_lead_gets_no_evidence", heir == "bob" or not d.host_hand_over(dave, _peer("bob")))
	_check("handover_after_the_hold", d.host_hand_over(dave, _peer(heir)) and not d.roles.has(dave) and Net.away.is_empty())
	await _wait(1.0)
	after = await _report_of("bob")
	# P33-01: the Lead never has evidence as well. Bob gives his to somebody else if he becomes the Lead.
	var now: Array = dave_roles if Roles.LEAD in dave_roles else roles + dave_roles
	_check("bob_takes_over", heir != "bob" or (_only_their_roles(after, now) and now.all(func(r: String) -> bool: return r in after["roles"]) and (after["roles"] as Array).size() == now.size() \
		and (after["evidence"] as Array).size() == (inv.sent_ids[_peer("bob")] as Array).size()), after)
	_check("nobody_leads_and_digs", d.roles.values().all(func(r: Array) -> bool: return not Roles.LEAD in r or r.size() == 1) \
		and Roles.ALL.all(func(r: String) -> bool: return d.roles.values().any(func(x: Array) -> bool: return r in x)), d.roles)
	_say("back dave")
	await _until(func() -> bool: return _peer("dave") != 0, 20.0)
	await _wait(1.5)
	var ghost: Dictionary = await _report_of("dave")
	_check("dave_is_a_ghost_with_nothing", ghost.get("ghost", false) and (ghost["evidence"] as Array).is_empty() and (ghost["leads"] as Array).is_empty() \
		and (ghost["slips"] as Array).is_empty() and int(ghost["items"]) == 0 and int(ghost["sheets"]) == 0 and int(ghost["options"]) == 0 \
		and (ghost["manual"] as Array).is_empty() and (ghost["games"] as Array).is_empty(), ghost)
	# 4. The front door.
	var hello := {"v": Net.PROTOCOL, "pid": "someone-new", "pw": ""}
	Net.host_kick(_peer("dave"), false)
	_check("kicked", await _until(func() -> bool: return _peer("dave") == 0, 6.0))
	_check("kicked_player_stays_out", Net.refusal({"v": Net.PROTOCOL, "pid": "dave", "pw": ""}, "") != "")
	_check("open_door", Net.refusal(hello, "") == "", Net.refusal(hello, ""))
	Net.locked = true
	_check("lock", Net.refusal(hello, "").contains("locked") and Net.refusal({"v": Net.PROTOCOL, "pid": "bob"}, "") == "")
	Net.locked = false
	Net.password = "sesame"
	_check("password", Net.refusal(hello, "").contains("password") and Net.refusal(hello.merged({"pw": "sesame"}, true), "") == "")
	Net.password = ""
	Net.max_players = 3
	_check("max_players", Net.refusal(hello, "").contains("full"))
	Net.max_players = 4
	Net._blocked_ips["10.0.0.9"] = true
	_check("ban_covers_the_address", Net.refusal(hello, "10.0.0.9").contains("banned"))
	_check("old_build_refused", Net.refusal({"v": 1, "pid": "someone-new"}, "").contains("version"))
	await _wait(4.0)  # dave tries once more on his own; net_soak.py checks what he was told
	_check("kicked_player_did_not_get_back_in", _peer("dave") == 0 and Net.players.size() == 3)
	# 5. Someone new walks in while the team reads the paper: they wait, then they're on the team.
	d._deadline_ms = Time.get_ticks_msec() + 100
	await _until(func() -> bool: return Session.state == Session.State.RESULTS, 5.0)
	d._deadline_ms += 60000  # --fast shows the results for a few seconds only
	_say("stranger mallory")
	await _until(func() -> bool: return _peer("mallory") != 0, 15.0)
	await _wait(1.0)
	var fresh: Dictionary = await _report_of("mallory")
	_check("newcomer_waits_out_the_results", str(fresh.get("wait", "")) != "" and (fresh["evidence"] as Array).is_empty() and int(fresh["items"]) == 0, fresh)
	d._to_lobby()
	await _until(func() -> bool: return Session.state == Session.State.LOBBY, 8.0)
	await _wait(1.0)
	fresh = await _report_of("mallory")
	_check("newcomer_joins_the_team", not fresh.get("ghost", true) and str(fresh["wait"]) == "", fresh)


func _crash() -> void:
	var d := _node("Director") as Director
	var inv := _node("Investigation") as Investigation
	await _until(func() -> bool: return Net.players.size() == 4, 25.0)
	await _start_case("case_01")
	await _dress_case()
	d._deadline_ms = Time.get_ticks_msec() + 222000
	await _wait(3.0)  # lab results in the printer come out before the photograph is taken
	var expect := {"saved": d.save_snapshot(), "left": d.time_left(), "board": inv.board_node().state_hash(), "reports": {}, "roles": {}}
	for pid: String in ["bob", "carol", "dave"]:
		expect["reports"][pid] = await _report_of(pid)
		expect["roles"][pid] = d.roles[_peer(pid)]
	expect["roles"]["host"] = d.roles[1]
	var f := FileAccess.open("user://soak_expect.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(JSON.from_native(expect)))
	f.close()
	_say("crash host")


func _resumed() -> void:
	var d := _node("Director") as Director
	var inv := _node("Investigation") as Investigation
	var board := inv.board_node()
	var expect: Dictionary = JSON.to_native(JSON.parse_string(FileAccess.get_file_as_string("user://soak_expect.json")))
	_check("snapshot_was_saved", expect["saved"])
	await _wait(0.5)
	var card: Variant = _node("LobbyUI").get("_resume")
	_check("resume_is_offered", card != null)
	_node("LobbyUI").call("_close_resume")
	_check("resumes", d.host_resume() and Session.state == Session.State.INVESTIGATION)
	var leads := _node("Leads") as Leads
	leads._activity().idle_tick.disconnect(leads._on_idle)
	_check("same_time_left", absf(d.time_left() - float(expect["left"])) < 0.5, d.time_left())
	_check("clock_waits_for_the_team", d.clock_paused or Net.away.is_empty())
	_check("same_board", board.state_hash() == int(expect["board"]))
	_check("whole_team_returns", await _until(func() -> bool: return Net.players.size() == 4 and Net.away.is_empty(), 45.0), Net.away)
	await _wait(1.5)
	for pid: String in ["host", "bob", "carol", "dave"]:
		_check("%s_same_role" % pid, d.roles.get(_peer(pid), []) == expect["roles"][pid])
	for pid: String in expect["reports"]:
		var now := await _report_like(expect["reports"][pid], pid)
		var diff := _same(expect["reports"][pid], now, KEPT)
		_check("%s_got_everything_back" % pid, diff == "", diff)
		_check("%s_only_got_their_own" % pid, _only_their_roles(now, expect["roles"][pid]), now)
	_check("clock_runs_again", not d.clock_paused and d.time_left() < float(expect["left"]))
	d._deadline_ms = Time.get_ticks_msec() + 200
	await _until(func() -> bool: return Session.state == Session.State.RESULTS, 5.0)
	_check("snapshot_gone_after_the_case", not FileAccess.file_exists(ResumeStore.path))
	d.request_continue()
	await _until(func() -> bool: return Session.state == Session.State.LOBBY, 6.0)
	for id: String in ["case_02", "case_03", "case_04"]:
		await _wait(1.8)  # the board finishes falling off the wall
		_check("%s_starts" % id, await _start_case(id))
		var iids: Array = []
		for i: int in 6:
			iids.append(board._add_item(1, inv._sheet_data(d._current["evidence"][i], false), Vector2(-4.0 + i * 1.4, 0.2)))
		await _wait(0.5)
		_scribble.rpc(iids)
		await _wait(5.0)
		var want := 0
		var hashes: Array = []
		for go: int in 4:  # asking three people takes a while on this line, and the board may move on meanwhile
			want = board.state_hash()
			hashes.clear()
			for pid: String in ["bob", "carol", "dave"]:
				var r: Dictionary = await _report_of(pid)
				hashes.append(int(r.get("board", 0)))
			if hashes.all(func(h: int) -> bool: return h == want):
				break
			print("[soak] %s boards differ: %d %s, the host is at %d now" % [id, want, hashes, board.state_hash()])
			await _wait(1.0)
		_check("%s_no_desync" % id, hashes.all(func(h: int) -> bool: return h == want) and board.items.size() >= 30, [want, hashes, board.items.size()])
		d._deadline_ms = Time.get_ticks_msec() + 100
		await _until(func() -> bool: return Session.state == Session.State.RESULTS, 5.0)
		d.request_continue()
		_check("%s_back_to_the_lobby" % id, await _until(func() -> bool: return Session.state == Session.State.LOBBY, 6.0))
	_check("nobody_dropped", Net.players.size() == 4 and Net.away.is_empty())
