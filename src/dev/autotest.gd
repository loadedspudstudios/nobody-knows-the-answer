extends Node
## P1-11: headless multiplayer smoke test. Inactive unless launched with `--autotest`.
##   host:    godot --headless -- --host --autotest --expect=4
##   clients: godot --headless -- --join=127.0.0.1 --name=Bob --autotest
## Each client walks, sits, picks up and throws a prop, then reports to the host.
## The host also checks the session state machine and prints AUTOTEST PASS / FAIL.
## Phase 2 adds the full lobby loop (pass --fast for short timers): desk claims, cosmetics,
## a locked folder, a declined vote, a unanimous vote, reveal, briefing role swap, results,
## a second case with a unanimous reveal skip, and privacy checks on every client.
## To try one part again: --part=lobby on the host stops before the first case, --part=case plays only that case.

const TIMEOUT_S: float = 220.0

var active: bool = false
var _expect: int = 2
var _part: String = ""
var _reports: Dictionary = {}
var _host_checks: Dictionary = {}
var _started_ms: int = 0
var _done: bool = false
var _expect_ghost: bool = false
var _ghost_r: Dictionary = {}
var _p17: P17Test
var _p18: P18Test
var _layout: LayoutTest
var _p29: P29Test
var _p19: P19Test
var _p20: P20Test
var _p24: P24Test
var _p25: P25Test
var _p26: P26Test
var _p27: P27Test
var _p30: P30Test
var _p21: P21Test
var _p31: P31Test
var _p32: P32Test
var _p33: P33Test
var _p34: P34Test
var _p28: P28Test


func _ready() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.has("soak"):  # P16-07: tools/net_soak.py
		var soak := SoakTest.new()
		soak.name = "Soak"
		add_child(soak)
		soak.begin(args)
		return
	if args.has("sync_probe"):  # P16-09: tools/net_smooth.py
		var probe := SyncProbe.new()
		probe.name = "SyncProbe"
		add_child(probe)
		probe.begin(args)
		return
	_p18 = P18Test.new()
	_p18.name = "P18"
	add_child(_p18)
	_layout = LayoutTest.new()
	_layout.name = "Layout"
	add_child(_layout)
	_p29 = P29Test.new()
	_p29.name = "P29"
	add_child(_p29)
	_p19 = P19Test.new()
	_p19.name = "P19"
	add_child(_p19)
	_p20 = P20Test.new()
	_p20.name = "P20"
	add_child(_p20)
	_p24 = P24Test.new()
	_p24.name = "P24"
	add_child(_p24)
	_p25 = P25Test.new()
	_p25.name = "P25"
	add_child(_p25)
	_p26 = P26Test.new()
	_p26.name = "P26"
	add_child(_p26)
	_p27 = P27Test.new()
	_p27.name = "P27"
	add_child(_p27)
	_p21 = P21Test.new()
	_p21.name = "P21"
	add_child(_p21)
	_p31 = P31Test.new()
	_p31.name = "P31"
	add_child(_p31)
	_p32 = P32Test.new()
	_p32.name = "P32"
	add_child(_p32)
	_p33 = P33Test.new()
	_p33.name = "P33"
	add_child(_p33)
	_p34 = P34Test.new()
	_p34.name = "P34"
	add_child(_p34)
	VerdictScene.off = args.has("autotest") or (args.has("screenshot") and not args.has("p34_shots"))
	_p28 = P28Test.new()
	_p28.name = "P28"
	add_child(_p28)
	_p30 = P30Test.new()
	_p30.name = "P30"
	add_child(_p30)
	if args.has("screenshot"):
		_screenshot.call_deferred(str(args["screenshot"]), args)
	active = args.has("autotest")
	if not active:
		return
	_p17 = P17Test.new()
	_p17.name = "P17"
	add_child(_p17)
	_expect = int(args.get("expect", "2"))
	_expect_ghost = args.has("ghost")
	_part = str(args.get("part", ""))
	_started_ms = Time.get_ticks_msec()
	_run.call_deferred()


func _log(msg: String) -> void:
	print("[autotest %s] %s" % ["host" if multiplayer.is_server() else str(multiplayer.get_unique_id()), msg])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	while get_tree().current_scene == null or get_tree().current_scene.name != "Office":
		await _wait(0.2)
	await _wait(0.5)
	if Net.mode == Net.Mode.HOST:
		await _run_host()
	elif _expect_ghost:
		await _run_ghost()
	else:
		await _run_client()


func _timed_out() -> bool:
	return Time.get_ticks_msec() - _started_ms > TIMEOUT_S * 1000.0


# --- host ----------------------------------------------------------------------

func _run_host() -> void:
	while Net.players.size() < _expect and not _timed_out():
		await _wait(0.25)
	_host_checks["all_joined"] = Net.players.size() >= _expect
	var me_p := Player.find(get_tree(), 1)
	var ap := me_p.get("_anim") as AnimationPlayer if me_p else null
	_host_checks["anim_clips_loaded"] = ap != null and CharacterLook.CLIPS.all(func(c: String) -> bool: return ap.has_animation(c))
	_log("players joined: %d/%d" % [Net.players.size(), _expect])
	await _wait(1.0)
	_host_checks["state_lobby_to_vote"] = Session.request_state(Session.State.VOTE)
	_host_checks["state_illegal_rejected"] = not Session.request_state(Session.State.INVESTIGATION)
	await _wait(0.3)
	_host_checks["state_vote_to_lobby"] = Session.request_state(Session.State.LOBBY)
	if _part != "case" and _part != "endings":
		_host_checks.merge(await _p17.host_run())
		_host_checks.merge(await _p18.host_run())
		_host_checks.merge(await _layout.host_run())
	_tell_clients_go.rpc()
	while _reports.size() < _expect - 1 and not _timed_out():
		await _wait(0.25)
	for id: int in _reports:
		var p := Player.find(get_tree(), id)
		_host_checks["host_sees_%d_moved" % id] = p != null and p.global_position.distance_to(Vector3(0, 0, 0)) > 0.1
	if _part != "lobby" and _part != "endings":
		await _run_host_loop()
	if _part == "endings":  # P34-13: a culprit it wasn't written with, once per Easy and Medium case. A run of its own, next to the other two
		_host_checks.merge(await _p34.rules())
		_host_checks.merge(await _p34.endings())
		_send_loop_report.rpc()
		await _collect_loop_reports()
	_finish()


# --- Phase 2 lobby loop (host side) -------------------------------------------------

var _loop_reports: Dictionary = {}


func _director() -> Director:
	return get_tree().current_scene.get_node("Director") as Director


func _await_state(s: Session.State, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Session.state != s and Time.get_ticks_msec() < end:
		await _wait(0.05)
	return Session.state == s


func _run_host_loop() -> void:
	var d := _director()
	var tie := Roles.assign([1, 2], {1: Roles.LEAD, 2: Roles.LEAD}, RandomNumberGenerator.new())
	_host_checks["roles_tie_resolved"] = (Roles.LEAD in tie[1]) != (Roles.LEAD in tie[2])
	_host_checks["host_has_catalog"] = d.catalog.size() == 18
	_tell_clients_loop.rpc()
	# P5-07: lobby fun. The printer prints silly cover pages (at most 4 lying around), the phone takes prank calls.
	var dist := get_tree().current_scene.get_node("Distractions") as Distractions
	var host_p := Player.find(get_tree(), 1)
	var printer := get_tree().current_scene.get_node("Printer") as Fixture
	for i: int in 5:
		dist.host_fixture(printer, host_p)
	var barked := [false]
	dist.intercom_said.connect(func(_t: String) -> void: barked[0] = true, CONNECT_ONE_SHOT)
	dist.host_fixture(get_tree().current_scene.get_node("Telephone") as Fixture, host_p)
	await _wait(0.2)
	_host_checks["lobby_cover_pages_capped"] = dist._cover_pages().size() == Distractions.MAX_LOBBY_SHEETS
	_host_checks["lobby_prank_call_answered"] = barked[0]
	# Phase 9: four side rooms (and the Break Room, P18); doors open for anyone in the lobby; a prop thrown into a room stays there.
	var side_rooms := get_tree().get_nodes_in_group("side_rooms")
	_host_checks["side_rooms_built"] = side_rooms.size() == 5
	var interro: SideRoom = side_rooms.filter(func(r: Node) -> bool: return (r as SideRoom).id == "interrogation").front()
	interro.door.host_interact(host_p)
	await _wait(0.6)
	_host_checks["side_door_opens_in_lobby"] = interro.door.open and interro.dressing.visible
	var duck := get_tree().current_scene.get_node("Props/Duck") as Prop
	var duck_home := duck.global_position
	duck.global_position = interro.to_global(Vector3(3.0, 0.3, -1.8))
	duck.call("_rescue_if_lost")
	_host_checks["prop_in_side_room_not_rescued"] = interro.contains_point(duck.global_position)
	duck.global_position = duck_home
	var voice := get_tree().current_scene.get_node("Voice") as VoiceChat
	_voice_chatter(voice, PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]), 12)
	d.host_claim(1, Roles.LEAD)
	await _wait(1.0)
	var claimed := d.claims.duplicate()
	_host_checks["claims_received"] = claimed.size() == Net.players.size()
	_host_checks["voice_available"] = voice.available
	_host_checks["voice_host_heard_clients"] = Net.players.keys().all(func(id: int) -> bool: return id == 1 or voice.heard_from.has(id))
	var hat_ok := true
	for id: int in Net.players:
		if id != 1:
			hat_ok = hat_ok and int(Net.players[id]["cosmetics"]["hat"]) == 2
	_host_checks["lobby_cosmetics_applied"] = hat_ok
	# Locked folder (needs 20 reputation) is refused.
	d.request_propose("case_05")
	await _wait(0.3)
	_host_checks["locked_case_rejected"] = Session.state == Session.State.LOBBY
	# Declined vote returns to the lobby.
	_host_checks["vote_started"] = false
	d.vote_started.connect(func(_i: Dictionary) -> void: _host_checks["vote_started"] = true, CONNECT_ONE_SHOT)
	d.request_propose("case_02")
	_host_checks["vote_decline_returns_lobby"] = await _await_state(Session.State.LOBBY, 3.0)
	_host_checks["audio_lobby_music"] = Audio.current_track() == Audio.LOBBY
	# Unanimous vote starts the case.
	await _wait(0.3)
	var history_before: int = d._agency.history.size()
	d.request_propose("case_06")
	_host_checks["vote_unanimous_starts_reveal"] = await _await_state(Session.State.REVEAL, 3.0)
	_host_checks["first_reveal_not_skippable"] = d._current.get("skippable", true) == false
	# P6-08: sounds come from the generated files, and the reveal has no music under the stingers.
	_host_checks["audio_sfx_from_files"] = ["thunk", "twang", "stamp", "printer", "stinger", "fanfare", "solved", "failed", "click"].all(
		func(n: String) -> bool: return Sfx.get_sound(n).resource_path.begins_with("res://assets/audio/sfx/"))
	_host_checks["audio_buses"] = AudioServer.get_bus_index(&"Music") >= 0 and AudioServer.get_bus_index(&"SFX") >= 0
	_host_checks["audio_reveal_quiet"] = Audio.current_track() == ""
	var honored := true
	for id: int in claimed:
		honored = honored and claimed[id] in d.roles.get(id, [])
	_host_checks["claims_honored"] = honored
	var roles_before := d.roles.duplicate(true)
	_host_checks["reveal_to_briefing"] = await _await_state(Session.State.BRIEFING, 6.0)
	_host_checks["audio_tension_in_briefing"] = Audio.current_track() == Audio.TENSION
	if Net.players.size() == 2:
		for id: int in Net.players:
			if id != 1:
				d.request_swap(id)
	await _wait(1.0)
	var swapped := false
	for id: int in d.roles:
		swapped = swapped or d.roles[id] != roles_before[id]
	_host_checks["briefing_role_swap"] = swapped
	_host_checks["briefing_to_investigation"] = await _await_state(Session.State.INVESTIGATION, 5.0)
	var inv := get_tree().current_scene.get_node("Investigation") as Investigation
	var private_ok := true
	for peer: int in inv.sent_ids:
		for eid: String in inv.sent_ids[peer]:
			var e: Dictionary = inv._by_id[eid]
			private_ok = private_ok and e["role"] in d.roles.get(peer, [])
		var expected := 0
		for e: Dictionary in d._current["evidence"]:
			if e["role"] in d.roles.get(peer, []) and (not e.get("hidden", false) or e["id"] in inv.unlocked_ids()):
				expected += 1  # fast clients may already have earned a hidden item
		private_ok = private_ok and (inv.sent_ids[peer] as Array).size() == expected
	_host_checks["evidence_sent_only_to_role_holders"] = private_ok
	# P9-01/P9-04: a case without rooms shuts and locks them; room screens may only ever serve the role holder.
	var rooms_ok := true
	var viewers_ok := true
	for r: Node in get_tree().get_nodes_in_group("side_rooms"):
		var sr := r as SideRoom
		var listed: bool = sr.id in d.host_case_rooms()  # P10: every case opens the Interrogation Room
		rooms_ok = rooms_ok and (listed or not sr.door.open) and sr.host_may_open(Player.find(get_tree(), 1)) == listed
		for peer: int in sr.host_viewers():
			var any_role := sr.id == "archive" and not (d.roles.get(peer, []) as Array).is_empty()  # P13-01: any role
			viewers_ok = viewers_ok and (sr.role in d.roles.get(peer, []) or any_role) and not d.is_ghost(peer)
	_host_checks["side_rooms_locked_for_roomless_case"] = rooms_ok
	_host_checks.merge(_p18.during_case())
	_host_checks.merge(_layout.during_case())
	_host_checks["room_viewers_are_role_holders"] = viewers_ok and (get_tree().get_nodes_in_group("side_rooms")[0] as SideRoom).host_viewers().size() >= 1
	# P3B-14: hidden evidence never leaves the host until someone earns it.
	var hidden_ids: Array = (d._current["evidence"] as Array).filter(func(e: Dictionary) -> bool: return e.get("hidden", false)).map(func(e: Dictionary) -> String: return e["id"])
	var none_early := hidden_ids.size() >= 3
	for peer: int in inv.sent_ids:
		for eid: String in inv.sent_ids[peer]:
			none_early = none_early and (not (eid in hidden_ids) or eid in inv.unlocked_ids())
	_host_checks["hidden_evidence_not_sent_early"] = none_early
	await _wait(0.5)
	_host_checks["freebies_on_island"] = get_tree().get_nodes_in_group("sheets").size() >= 5
	_host_checks["cover_pages_cleared_for_case"] = (get_tree().current_scene.get_node("Distractions") as Distractions)._cover_pages().is_empty()
	await _host_board_checks(inv, d)
	# Paper must never fall through the floor: slam one down, and drop one below the floor on purpose.
	inv.spawn_sheet({"title": "TEST", "text": "", "kind": "theory", "stamp": "", "eid": "", "role": ""}, Vector3(0, 2.5, 5.0), Vector3(0, -25, 0))
	var slam: Sheet = Sheet.find_last(get_tree())
	inv.spawn_sheet({"title": "TEST", "text": "", "kind": "theory", "stamp": "", "eid": "", "role": ""}, Vector3(1, -3.0, 5.0), Vector3.ZERO)
	var lost: Sheet = Sheet.find_last(get_tree())
	await _wait(1.2)
	_host_checks["fast_paper_stays_above_floor"] = slam.global_position.y > -0.02
	_host_checks["lost_paper_is_rescued"] = lost.global_position.y > -0.02
	await _wait(6.5)  # let the clients play their minigames (and pile onto the board)
	var bh := inv.board_node().state_hash()
	var same := _board_hashes.size() == Net.players.size() - 1
	for peer: int in _board_hashes:
		same = same and int(_board_hashes[peer]) == bh
	_host_checks["board_same_on_every_peer"] = same
	_host_checks["board_survived_concurrent_edits"] = inv.board_node().items.size() >= 3 + (Net.players.size() - 1)
	var unlocked_ok := not inv.unlocked_ids().is_empty() or (d.roles.size() == 2 and not Roles.LEAD in d.my_roles())  # P33: then the client leads, and only talks
	for peer: int in inv.sent_ids:
		for eid: String in inv.sent_ids[peer]:
			var e: Dictionary = inv._by_id[eid]
			unlocked_ok = unlocked_ok and e["role"] in d.roles.get(peer, []) and (not e.get("hidden", false) or eid in inv.unlocked_ids())
	_host_checks["unlocked_evidence_only_to_role_holders"] = unlocked_ok
	_host_checks.merge(_p33.private())
	d._deadline_ms += 40000  # room for the Phase 5 checks (and a mid-case ghost)
	await _host_distraction_checks(inv, d)
	_host_checks.merge(await _p19.host_run(_phone_target()))
	_host_checks.merge(await _p29.run())
	_host_checks.merge(await _p33.host_run())
	_host_checks.merge(await _p24.host_run())
	_host_checks.merge(await _p25.host_run())
	_host_checks.merge(await _p26.host_run())
	_host_checks.merge(await _p27.host_run())
	_host_checks.merge(await _p20.host_run())
	_host_checks.merge(await _p28.host_run())
	if _expect_ghost:
		await _host_ghost_checks(inv, d)
	d._deadline_ms = Time.get_ticks_msec() + 1000
	_host_checks["investigation_times_out_to_results"] = await _await_state(Session.State.RESULTS, 18.0)
	var res: Dictionary = (get_tree().current_scene.get_node("LobbyUI").get("last_result") as Dictionary)
	_host_checks["timeout_is_a_failed_case"] = res.get("solved", true) == false
	var act := get_tree().current_scene.get_node("Activity") as Activity
	var rep_ok: bool = int(act.last_report.get("party_size", 0)) == d.roles.size() and (act.last_report.get("players", []) as Array).size() == d.roles.size()
	var tasks_done := 0
	for pl: Dictionary in act.last_report.get("players", []):
		rep_ok = rep_ok and pl.has("busy_pct") and pl.has("longest_gap_s") and float(pl["busy_pct"]) >= 0.0
		rep_ok = rep_ok and int(pl["tasks"][0]) <= int(pl["tasks"][1])  # P33-21
		tasks_done += int(pl["tasks"][0])
	_host_checks["telemetry_report_at_%d_players" % d.roles.size()] = rep_ok and tasks_done >= 6 and (act.last_report.get("busy_pct_by_role", {}) as Dictionary).size() == 4
	_host_checks["paper_enforced"] = inv.paper.values().min() >= 0
	_host_checks["case_recorded"] = d._agency.history.size() == history_before + 1
	d.request_continue()
	_host_checks["results_to_lobby"] = await _await_state(Session.State.LOBBY, 5.0)
	_host_checks["roles_cleared"] = d.roles.is_empty()
	_host_checks.merge(_p21.rules())
	_host_checks.merge(_p31.rules())
	_host_checks.merge(_p32.rules())
	_host_checks.merge(_p33.rules())
	_host_checks.merge(await _p31.gear())
	_host_checks.merge(_p28.rules())
	if _part == "case":
		_send_loop_report.rpc(false)  # nobody has been at the window yet
		await _collect_loop_reports()
		return
	_host_checks.merge(_p21.after_case(res))
	_host_checks.merge(_p21.growth())
	# P4-11: the board clears on return, then works as a doodle board in the lobby.
	var board := inv.board_node()
	await _wait(0.3)
	_host_checks["board_clears_in_lobby"] = board.items.is_empty() and board.strings.is_empty() and board.doodle
	await _wait(1.4)  # the falling-off animation blocks new pins until it's done
	_host_checks["lobby_doodle_works"] = board.host_note(1, "", Vector2(0, 0), "doodle: is the printer haunted?") != ""
	# Second case: everyone has seen the reveal, so a unanimous skip works.
	await _wait(0.5)
	d.deal_all = false  # P33-18: this one is dealt like a real case
	d.request_propose("case_01")
	await _await_state(Session.State.REVEAL, 3.0)
	_host_checks["second_reveal_skippable"] = d._current.get("skippable", false) == true
	d.request_skip()
	_host_checks["unanimous_skip_to_briefing"] = await _await_state(Session.State.BRIEFING, 0.25 * Net.players.size() + 0.25)
	await _await_state(Session.State.INVESTIGATION, 6.0)
	_host_checks["case_start_wipes_doodles"] = board.items.is_empty() and not board.doodle
	_host_checks.merge(await _p33.dealt())
	await _host_interrogation_checks(inv, d)
	await _host_forensics_checks(inv, d)
	await _host_cctv_checks(inv, d)
	await _host_archive_checks(inv, d)
	await _host_phase14_checks(inv, d)
	await _host_phase15_checks(inv, d)
	# P4-09: one key link on the board (case 001: E03 contradicts E04) is worth 5 points.
	var k1 := _pin_test(inv, 1, "E03", "", Vector2(-3.0, 0.2))
	var k2 := _pin_test(inv, 1, "E04", "23:10", Vector2(0.0, 0.2))
	board.host_string(1, k1, k2, "contradicts")
	board.host_move(1, k1, InvestigationBoard.doubt_rect().get_center(), true)  # P27-03: and it is a lie
	# The host is the Lead this time (claims persist). Try a cancelled hold, then the right answer.
	await _wait(0.3)
	_host_checks["lead_got_shuffled_options"] = (inv.accusation_options.get("who", []) as Array).size() == 3
	var opts_text := JSON.stringify(inv.accusation_options)
	_host_checks["options_hide_case_ids"] = not (opts_text.contains("\"S1\"") or opts_text.contains("\"M1\"") or opts_text.contains("\"W1\""))
	var sol: Dictionary = d._current["solution"]
	var picks := {}
	for field: String in ["who", "how", "why"]:
		for token: String in inv._tokens[field]:
			if inv._tokens[field][token] == sol[field]:
				picks[field] = token
	_host_checks.merge(await _p34.window(inv, picks))
	inv.request_final({"why": picks["why"]})  # P34-01: the other two are on the window
	await _wait(0.5)
	inv.request_final_cancel()
	await _wait(3.0)
	_host_checks["final_answer_cancel_works"] = Session.state == Session.State.INVESTIGATION and not inv.submitted
	inv.request_final({"why": picks["why"]})
	_host_checks["accusation_submits_after_hold"] = await _await_state(Session.State.RESULTS, 5.0)
	res = (get_tree().current_scene.get_node("LobbyUI").get("last_result") as Dictionary)
	_host_checks["correct_accusation_solves"] = res.get("solved", false) == true and int(res.get("score", 0)) >= 60
	_host_checks["key_links_score_points"] = int(res.get("parts", {}).get("links", 0)) == 5 and int(res.get("parts", {}).get("key_found", 0)) == 1
	_host_checks["p27_a_right_call_scores_five"] = int(res["parts"]["calls"]) == 5 and (res["recap"]["untrue"] as Array).filter(func(u: Dictionary) -> bool: return u["called"]).size() == 1
	_host_checks["reputation_earned"] = int(res.get("rep", 0)) == int(res.get("score", 0)) / 10 and d._agency.reputation >= 6
	d.request_continue()
	await _await_state(Session.State.LOBBY, 5.0)
	await _collect_loop_reports()


func _collect_loop_reports() -> void:
	var until := Time.get_ticks_msec() + 60000  # a clock of its own: TIMEOUT_S is long gone after a full run
	while _loop_reports.size() < _expect - 1 and Time.get_ticks_msec() < until:
		await _wait(0.25)
	_host_checks["every_client_played_the_cases"] = _loop_reports.size() >= _expect - 1  # one that dropped out must not count as a pass
	for id: int in _loop_reports:
		var r: Dictionary = _reports.get(id, {})
		r.merge(_loop_reports[id])
		_reports[id] = r


@rpc("authority", "reliable")
func _send_loop_report(window: bool = true) -> void:
	if window:
		_lr.merge(_p34.outside())
	_loop_report.rpc_id(1, _lr)


@rpc("any_peer", "reliable")
func _loop_report(result: Dictionary) -> void:
	if multiplayer.is_server():
		_loop_reports[multiplayer.get_remote_sender_id()] = result


func _finish() -> void:
	if _done:
		return
	_done = true
	var ok := true
	_log("---- host checks ----")
	for k: String in _host_checks:
		_log("%s: %s" % [k, _host_checks[k]])
		ok = ok and bool(_host_checks[k])
	for id: int in _reports:
		_log("---- client %d (%s) ----" % [id, Net.display_name(id)])
		var r: Dictionary = _reports[id]
		for k: String in r:
			_log("%s: %s" % [k, r[k]])
			if r[k] is bool:
				ok = ok and bool(r[k])
	if _expect_ghost:
		_log("---- ghost ----")
		if _ghost_r.is_empty():
			_log("missing ghost report")
			ok = false
		for k: String in _ghost_r:
			_log("%s: %s" % [k, _ghost_r[k]])
			if _ghost_r[k] is bool:
				ok = ok and bool(_ghost_r[k])
	if _reports.size() < _expect - 1:
		_log("missing reports: got %d of %d" % [_reports.size(), _expect - 1])
		ok = false
	print("AUTOTEST %s" % ("PASS" if ok else "FAIL"))
	_quit_all.rpc()
	await _wait(0.5)
	get_tree().quit(0 if ok else 1)


@rpc("any_peer", "reliable")
func _report(result: Dictionary) -> void:
	if multiplayer.is_server():
		_reports[multiplayer.get_remote_sender_id()] = result


@rpc("authority", "reliable")
func _quit_all() -> void:
	get_tree().quit()


# --- client --------------------------------------------------------------------

var _go: bool = false


@rpc("authority", "reliable")
func _tell_clients_go() -> void:
	_go = true


func _run_client() -> void:
	var me := multiplayer.get_unique_id()
	var r := {}
	while Player.find(get_tree(), me) == null and not _timed_out():
		await _wait(0.2)
	while not _go and not _timed_out():
		await _wait(0.2)
	var p := Player.find(get_tree(), me)
	r["spawned_locally"] = p != null
	r["sees_all_players"] = get_tree().get_nodes_in_group("players").size() == Net.players.size()
	r["roster_has_names"] = Net.players.has(1) and Net.players.has(me)
	r["state_is_lobby"] = Session.state == Session.State.LOBBY
	if p == null:
		_report.rpc_id(1, r)
		return
	# Spread clients out so they don't collide with each other.
	var lane := float(Net.color_index(me))
	# 0) mouse look: real motion events must turn the camera (a HUD control once swallowed them)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var yaw0: float = p.get("_yaw")
	var look := InputEventMouseMotion.new()
	look.relative = Vector2(40, 0)
	look.position = get_viewport().get_visible_rect().size / 2
	Input.parse_input_event(look)
	await _wait(0.1)
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	r["mouse_look_checked"] = "yes" if captured else "skipped (headless can't capture the mouse)"
	r["mouse_look_turns"] = not captured or absf(float(p.get("_yaw")) - yaw0) > 0.05
	p.set("_yaw", yaw0)
	# 1) walk
	p.global_position = Vector3(-3.0 + lane * 2.0, 0.05, 4.0)
	await _wait(0.4)
	var start := p.global_position
	p.forced_input = Vector2(0, -1)
	await _wait(1.0)
	p.forced_input = Vector2.ZERO
	r["walk_distance_m"] = snappedf(p.global_position.distance_to(start), 0.01)
	r["walked"] = p.global_position.distance_to(start) > 1.5
	# 2) sit on a chair and stand up
	var chairs := ["OpenDesk/Chair", "ForensicBench/Chair", "IntelDesk/Chair", "FieldDesk/Chair"]
	var chair := get_tree().current_scene.get_node(chairs[int(lane) % chairs.size()]) as Seat
	p.global_position = chair.global_position + Vector3(0, 0.05, 0.9)
	await _wait(0.3)
	p.request_interact.rpc_id(1, chair.get_path())
	await _wait(0.6)
	r["sat_down"] = p.sitting and chair.occupant_id == me
	p.request_interact.rpc_id(1, chair.get_path())
	await _wait(0.6)
	r["stood_up"] = not p.sitting and chair.occupant_id == 0
	# 3) pick up a prop and throw it
	var props := ["Duck", "PaperBall2", "Stapler", "PaperBall1"]
	var prop := get_tree().current_scene.get_node("Props/" + props[int(lane) % props.size()]) as Prop
	await _wait(0.3)
	p.global_position = prop.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.0)
	await _wait(0.4)
	p.request_interact.rpc_id(1, prop.get_path())
	await _wait(0.6)
	r["picked_up"] = prop.holder_id == me
	var before := prop.global_position
	p.request_release.rpc_id(1, Vector3(0, 0.2, 1).normalized(), true)
	await _wait(1.5)
	r["released"] = prop.holder_id == 0
	r["throw_distance_m"] = snappedf(prop.global_position.distance_to(before), 0.01)
	r["prop_flew"] = prop.global_position.distance_to(before) > 1.0
	# 3b) pick it up again and place it on the island top
	p.global_position = prop.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.0)
	await _wait(0.4)
	p.request_interact.rpc_id(1, prop.get_path())
	await _wait(0.5)
	var island := get_tree().current_scene.get_node("CentralIsland") as Node3D
	var spot := island.global_position + Vector3(0.9 - 0.6 * lane, 0.475, 0.55)
	p.global_position = spot * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.3)
	await _wait(0.4)
	p.request_place.rpc_id(1, spot, Vector3.UP)
	await _wait(1.0)
	r["placed_on_island"] = prop.holder_id == 0 and prop.global_position.distance_to(spot) < 0.25
	# 4) ping
	p.request_ping.rpc_id(1, Vector3(0, 1, -4.9))
	await _wait(0.3)
	_log("report: %s" % r)
	_report.rpc_id(1, r)


# --- Phase 2 lobby loop (client side) --------------------------------------------------

func _voice_chatter(voice: VoiceChat, packet: PackedByteArray, count: int) -> void:
	for k: int in count:
		voice.send_packet(packet)
		await get_tree().create_timer(0.25).timeout


func _check_voice_heard(voice: VoiceChat, me: int) -> void:
	var others: Array = Net.players.keys().filter(func(id: int) -> bool: return id != me)
	var end := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end and not others.all(func(id: int) -> bool: return voice.heard_from.has(id)):
		await get_tree().create_timer(0.1).timeout
	_lr["voice_heard_everyone_else"] = others.all(func(id: int) -> bool: return voice.heard_from.has(id))
	if not _lr["voice_heard_everyone_else"]:
		_log("voice: heard %s of %s, received %d" % [voice.heard_from.keys(), others, voice.packets_received])
	_lr["voice_not_echoed_to_self"] = not voice.heard_from.has(me)


var _lr: Dictionary = {}
var _lobby_returns: int = 0


@rpc("authority", "reliable")
func _tell_clients_loop() -> void:
	var d := get_tree().current_scene.get_node("Director") as Director
	var me := multiplayer.get_unique_id()
	var lane := Net.color_index(me)
	var peers: Array = Net.players.keys()
	peers.sort()
	_lr["got_catalog"] = d.catalog.size() == 18
	_lr["catalog_is_public_only"] = not JSON.stringify(d.catalog).contains("solution")
	d.request_claim.rpc_id(1, [Roles.LEAD, Roles.FORENSIC, Roles.INTEL if Net.players.size() > 3 else Roles.FIELD, Roles.FIELD][lane])  # P33: at 3, Forensics has Intelligence too
	var voice := get_tree().current_scene.get_node("Voice") as VoiceChat
	# Voice packets are unreliable by design (and 4 instances share one CPU here), so everyone chatters
	# for a few seconds and each client checks that every teammate got through at least once.
	_voice_chatter(voice, PackedByteArray([9, 8, 7, 6, 5, 4, 3, 2]), 12)
	_check_voice_heard(voice, me)
	var c: Dictionary = Net.players[me]["cosmetics"].duplicate()
	c["hat"] = 2
	d.request_cosmetics.rpc_id(1, c)
	d.vote_started.connect(func(info: Dictionary) -> void:
		var decline: bool = info["case_id"] == "case_02" and lane == 1
		d.request_vote.rpc_id(1, not decline))
	d.reveal_started.connect(func(_p: Array, _s: float, skippable: bool) -> void:
		if skippable:
			d.request_skip.rpc_id(1))
	d.briefing_started.connect(func(_b: Dictionary, _s: float, _w: float) -> void:
		# Lanes 1 and 2 swap with each other; with only two players, lane 1 swaps with the host.
		if lane == 1:
			d.request_swap.rpc_id(1, _peer_with_lane(2) if Net.players.size() > 2 else 1)
		elif lane == 2:
			d.request_swap.rpc_id(1, _peer_with_lane(1)))
	d.investigation_started.connect(func(_s: float) -> void:
		_investigations += 1
		if _investigations == 1:
			_client_investigate()
		elif _investigations == 2:
			_client_interrogation(lane)
		var hat2: Dictionary = Net.players[me]["cosmetics"].duplicate()
		hat2["hat"] = 0
		d.request_cosmetics.rpc_id(1, hat2)
		_lr["my_role_received"] = not d.my_roles().is_empty()
		var ui := get_tree().current_scene.get_node("LobbyUI")
		var b: Dictionary = ui.get("last_briefing")
		_lr["briefing_received"] = b.has("suspects") and b.has("summary")
		_lr["briefing_has_no_secrets"] = not (b.has("solution") or b.has("evidence") or b.has("contradictions") or JSON.stringify(b).contains("\"motive_id\""))
		_lr["reveal_panels_all_players"] = (ui.get("last_panels") as Array).size() == Net.players.size() + 1)
	d.results_shown.connect(func(r: Dictionary) -> void:
		_lr["results_reveal_solution"] = str(r["solution"]["who"]) != "?" and str(r["solution"]["who"]) != ""
		_lr["p27_recap_comes_with_the_results"] = (r["recap"]["links"] as Array).size() == 3
		_lr["no_wardrobe_change_mid_case"] = int(Net.players[me]["cosmetics"]["hat"]) == 2
		d.request_continue.rpc_id(1))
	# P14-07: every lead and request slip this client receives must be its own.
	var leads := get_tree().current_scene.get_node("Leads") as Leads
	var inv0 := get_tree().current_scene.get_node("Investigation") as Investigation
	_lr["leads_and_slips_only_mine"] = true
	leads.changed.connect(func() -> void:
		var mine := d.my_roles()
		var ok := true
		for s: Dictionary in leads.my_slips:
			ok = ok and s["to_role"] in mine
		for ld: Dictionary in leads.my_leads:
			if str(ld.get("eid", "")) != "":
				ok = ok and inv0.evidence.any(func(e: Dictionary) -> bool: return e["id"] == ld["eid"])
			if str(ld.get("dig", "")) != "":
				ok = ok and (inv0.digs.any(func(g: Dictionary) -> bool: return g["id"] == ld["dig"]) \
						or not Casework.of(self).mine(ld["dig"]).is_empty())  # P25: or one of my own lab and records jobs
			ok = ok and not JSON.stringify(ld).contains("solution")
		if not ok:
			_lr["leads_and_slips_only_mine"] = false)
	var dist := get_tree().current_scene.get_node("Distractions") as Distractions
	dist.changed.connect(func() -> void:
		if dist.jammed:
			_lr["saw_printer_jam"] = true
		if dist.drill_until_ms > 0:
			_lr["saw_fire_drill"] = true)
	dist.intercom_said.connect(func(_t: String) -> void: _lr["heard_intercom"] = true)
	dist.call_received.connect(func(_t: String, tip: bool) -> void:
		_calls += 1
		_tips += 1 if tip else 0)
	d.returned_to_lobby.connect(func() -> void:
		_lobby_returns += 1
		if _lobby_returns == 1:
			var target := _phone_target()
			_lr["phone_calls_only_to_answerer"] = _calls == (2 if target == me else 0) and _tips == (1 if target == me else 0)
			for k: String in ["saw_printer_jam", "saw_fire_drill", "heard_intercom"]:
				_lr[k] = _lr.get(k, false)
		if _lobby_returns == 2:
			_lr["never_received_case_files"] = d._cases.is_empty() and d._current.is_empty()
			_lr["case_wall_updated"] = (d.agency_public["wall"] as Array).size() >= 2
			_lr["back_in_lobby"] = Session.state == Session.State.LOBBY
			var bd := get_tree().current_scene.get_node("InvestigationBoard") as InvestigationBoard
			_lr["board_cleared_on_return"] = bd.items.is_empty() and bd.strings.is_empty()
			_lr.merge(await _p21.client_run())
			_lr.merge(_p24.client_run())
			_lr.merge(await _p31.client_run())
			_lr.merge(await _p31.gear())
			_lr.merge(await _p28.client_run())
			_log("loop report: %s" % _lr)
			_loop_report.rpc_id(1, _lr))


func _client_interrogation(lane: int) -> void:
	## P10-04 from a client: lane 1 watches through the one-way window, everyone else stays away from it.
	var iv := get_tree().current_scene.get_node("Interrogation") as Interrogation
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	_lr["never_got_field_interview_view"] = true
	_lr["observer_view_only_at_glass"] = true
	iv.talk_view_changed.connect(func(v: Dictionary) -> void:
		if not v.is_empty():
			_lr["never_got_field_interview_view"] = false)
	iv.observer_view_changed.connect(func(v: Dictionary) -> void:
		if not v.is_empty() and not Interrogation.at_glass(me.global_position):
			_lr["observer_view_only_at_glass"] = false
		if not (v.get("signs", []) as Array).is_empty():
			_lr["observer_saw_their_nerves"] = v.has("hits"))
	# P11-05: only the Forensic ever gets the lab screen, and they see the readout once it's done.
	var lab := get_tree().current_scene.get_node("ForensicsLab") as ForensicsLab
	var d := _director()
	var forensic: bool = Roles.FORENSIC in d.my_roles()
	if forensic:
		_lr["forensic_saw_lab_readout"] = false
	else:
		_lr["never_got_lab_screen"] = true
	lab.view_changed.connect(func(v: Dictionary) -> void:
		if forensic and v.get("step", "") == "done" and v.has("readout"):
			_lr["forensic_saw_lab_readout"] = true
		elif not forensic and not v.is_empty():
			_lr["never_got_lab_screen"] = false)
	# P12: only the Intel ever gets the CCTV footage or the keypad; they see the match; the locker opens for everyone.
	var cctv := get_tree().current_scene.get_node("Cctv") as Cctv
	var intel: bool = Roles.INTEL in d.my_roles()
	if intel:
		_lr["intel_saw_cctv_match"] = false
	else:
		_lr["never_got_cctv_footage"] = true
	_lr["locker_opened_for_everyone"] = false
	cctv.view_changed.connect(func(v: Dictionary) -> void:
		if intel and v.get("done", false) and v.has("eid") and (v["feeds"] as Array).size() == 3 and not v.has("answer"):
			_lr["intel_saw_cctv_match"] = true
		elif not intel and not v.is_empty():
			_lr["never_got_cctv_footage"] = false)
	cctv.keypad_changed.connect(func(v: Dictionary) -> void:
		if not intel and not v.is_empty():
			_lr["never_got_cctv_footage"] = false)
	cctv.public_changed.connect(func() -> void:
		if cctv.locker_open:
			_lr["locker_opened_for_everyone"] = true)
	# P13: the Archive's search screen never carries the answer, and everyone sees the file found.
	var ar := get_tree().current_scene.get_node("Archive") as Archive
	_lr["archive_found_for_everyone"] = false
	_lr["archive_screen_has_no_answer"] = true
	ar.view_changed.connect(func(v: Dictionary) -> void:
		if v.has("answer") or v.has("box") or v.has("unlocks") or v.has("date"):
			_lr["archive_screen_has_no_answer"] = false)
	ar.public_changed.connect(func() -> void:
		if ar.file_found:
			_lr["archive_found_for_everyone"] = true)
	if lane == 1:
		_lr["observer_saw_their_nerves"] = false
		me.global_position = Vector3(Interrogation.GLASS_X + 0.8, 0.05, Interrogation.GLASS_Z)
	elif me.global_position.x < -7.5:
		me.global_position = Vector3(0, 0.05, 4.0)


var _investigations: int = 0
var _calls: int = 0
var _tips: int = 0


func _phone_target() -> int:
	## The autotest's phone always rings for the lowest-numbered client (or the host, solo).
	var ids: Array = _director().roles.keys() if not _director().roles.is_empty() else Net.players.keys()
	ids.sort()
	return ids[1] if ids.size() > 1 else 1


func _client_investigate() -> void:
	## Phase 3 checks from a client's seat: private evidence, sanitizing, paper budget, compare, lab.
	var d := get_tree().current_scene.get_node("Director") as Director
	var inv := get_tree().current_scene.get_node("Investigation") as Investigation
	var mine: Array = d.my_roles()
	var only_mine := not inv.evidence.is_empty()
	var clean := true
	for e: Dictionary in inv.evidence:
		only_mine = only_mine and e["role"] in mine
		clean = clean and not (e.has("matches") or e.has("about") or e.has("delay_s"))
		if e["kind"] == "lab":
			clean = clean and str(e["body"]).begins_with("Sample bagged")
	_lr["evidence_only_my_roles"] = only_mine
	_lr["evidence_sanitized"] = clean
	_lr["no_accusation_unless_lead"] = (Roles.LEAD in mine) or inv.accusation_options.is_empty()
	# P3B-14: minigames arrive per role, with labels only.
	var digs_ok := not inv.digs.is_empty()
	for g: Dictionary in inv.digs:
		digs_ok = digs_ok and g["role"] in mine
	_lr["minigames_only_my_roles"] = digs_ok
	var dj := JSON.stringify(inv.digs)
	_lr["minigames_sanitized"] = not (dj.contains("reply") or dj.contains("unlocks") or dj.contains("retry_s") or dj.contains("delay_s") or dj.contains("\"next\"") or dj.contains("\"requires\""))
	_client_phase29()
	_client_digs(inv, mine)
	_client_board()
	await _wait(0.6)
	_lr["sees_freebie_sheets"] = get_tree().get_nodes_in_group("sheets").size() >= 5
	# Paper budget: try to print the same item 5 times from one role; only 4 may print.
	var first: Dictionary = {}
	for e: Dictionary in inv.evidence:
		if e["kind"] != "lab":
			first = e
			break
	if not first.is_empty():
		var role: String = first["role"]
		for i: int in 5:
			inv.request_print.rpc_id(1, str(first["id"]))
		await _wait(3.5)  # the shared printer queue serves every player's pages one at a time
		_lr["paper_budget_enforced"] = int(inv.paper[role]) == 0
		_lr["prints_became_sheets"] = get_tree().get_nodes_in_group("sheets").filter(func(n: Node) -> bool: return (n as Sheet).data.get("eid", "") == first["id"]).size() == 4
	# Forensic: print compare finds exactly one match; the lab result comes back and auto-prints.
	if Roles.FORENSIC in mine:
		for e: Dictionary in inv.evidence:
			if e["tool"] == "print_compare":
				for i: int in inv.suspects.size():
					inv.request_compare.rpc_id(1, str(e["id"]), i)
				await _wait(0.5)
				_lr["print_compare_one_match"] = (inv.compares.get(e["id"], {}) as Dictionary).values().count(true) == 1
				break
		for e: Dictionary in inv.evidence:
			if e["kind"] == "lab":
				inv.request_lab.rpc_id(1, str(e["id"]))
				await _wait(3.5)
				_lr["lab_result_returned"] = inv.labs.get(e["id"], {}).get("state", "") == "done" and not str(inv.evidence.filter(func(x: Dictionary) -> bool: return x["id"] == e["id"])[0]["body"]).begins_with("Sample bagged")
				_lr["lab_result_auto_printed"] = get_tree().get_nodes_in_group("sheets").any(func(n: Node) -> bool: return (n as Sheet).data.get("eid", "") == e["id"])
				break


func _client_phase29() -> void:
	_lr.merge(await _p29.run())
	_lr.merge(_p20.run())
	_lr.merge(_p24.run())
	_lr.merge(_p25.run())


var _board_hashes: Dictionary = {}


@rpc("any_peer", "reliable")
func _board_hash(h: int) -> void:
	_board_hashes[multiplayer.get_remote_sender_id()] = h


func _pin_test(inv: Investigation, peer: int, eid: String, stamp: String, p: Vector2) -> String:
	inv.spawn_sheet({"title": "TEST %s" % eid, "text": "", "kind": "statement", "stamp": stamp, "eid": eid, "role": ""}, Vector3(0, 1.0, 2.0), Vector3.ZERO)
	var s := Sheet.find_last(get_tree())
	s.holder_id = peer
	return inv.board_node().host_pin(peer, str(s.name), p)


func _host_board_checks(inv: Investigation, d: Director) -> void:
	## Phase 4 rules from the host's seat (case 006 is a 1-star case, so no difficulty gate).
	var board := inv.board_node()
	var peers: Array = Net.players.keys()
	peers.sort()
	var a: int = peers[0]
	var b: int = peers[peers.size() - 1]
	var i1 := _pin_test(inv, a, "E01", "", Vector2(-3.0, 0.0))
	var i2 := _pin_test(inv, b, "E12", "09:15", Vector2(3.5, 0.6))
	_host_checks["pin_takes_sheet_from_hands"] = i1 != "" and i2 != "" and get_tree().get_nodes_in_group("sheets").filter(func(n: Node) -> bool: return (n as Sheet).data.get("title", "") == "TEST E01" and not n.is_queued_for_deletion()).is_empty()
	_host_checks["timeline_snaps_to_ruler"] = is_equal_approx((board.items[i2]["p"] as Vector2).x, float(board.time_to_x("09:15")))
	# P29-13: a second thing from the same time goes above the first, not on top of it.
	_host_checks["p29_same_time_stacks"] = board._snap("zz", {"stamp": "09:15"}, Vector2(3.5, 0.0)).y - (board.items[i2]["p"] as Vector2).y > InvestigationBoard.ITEM_SIZE.y * 0.95
	var s1 := board.host_string(a, i1, i2, "contradicts")
	_host_checks["p29_nobody_is_told_of_a_clash"] = s1 != "" and board.strings[s1].keys().size() == 6 and not board.strings[s1].has("flag")
	var i3 := _pin_test(inv, a, "E09", "", Vector2(-1.0, 0.0))
	var s2 := board.host_string(a, i3, i1, "supports")
	# P29-13: new twine is plain; a colour gives it a meaning; plain twine never takes the meaning off again.
	var s3 := board.host_string(b, i3, i2, InvestigationBoard.PLAIN)
	var was: String = board.strings[s3]["t"]
	board.host_string(b, i3, i2, "supports")
	board.host_string(a, i3, i2, InvestigationBoard.PLAIN)
	_host_checks["p29_twine_starts_plain"] = was == "plain" and board.strings[s3]["t"] == "supports" and board.host_string(a, i1, i3, "purple") == ""
	board.host_cut(b, s3)
	_host_checks["key_link_counted"] = board.key_links_found() == 1
	_host_checks["strangers_cannot_touch_board"] = board.host_note(999, "", Vector2.ZERO, "hi") == "" and board.host_string(999, i1, i3, "linked") == ""
	var free_peer := -1
	for p: int in peers:
		var pl := Player.find(get_tree(), p)
		if pl and not pl.is_holding():
			free_peer = p
			break
	var unpinned := board.host_unpin(free_peer, i3)
	_host_checks["unpin_returns_to_hands"] = unpinned and not board.items.has(i3) and not board.strings.has(s2) and Player.find(get_tree(), free_peer).is_holding()
	var held := Sheet.find_last(get_tree())
	if held and held.holder_id == free_peer:
		held.queue_free()  # tidy up so the client tests start empty-handed


func _client_board() -> void:
	## P4-12: every client hammers the same items at once; all boards must end up identical.
	var board := get_tree().current_scene.get_node("InvestigationBoard") as InvestigationBoard
	var me := multiplayer.get_unique_id()
	var lane := Net.color_index(me)
	await _wait(2.0)
	var ids: Array = board.items.keys()
	ids.sort()
	if ids.size() >= 2:
		var rng := RandomNumberGenerator.new()
		for i: int in 12:
			board.request_move.rpc_id(1, str(ids[0]), Vector2(rng.randf_range(-4, 4), rng.randf_range(-0.8, 0.8)), false)
			await _wait(0.05)
		board.request_move.rpc_id(1, str(ids[0]), Vector2(-4.0 + lane, 0.3), true)
		board.request_string.rpc_id(1, str(ids[0]), str(ids[1]), InvestigationBoard.STRING_TYPES[lane % 3])
		board.request_note.rpc_id(1, str(ids[1]), Vector2.ZERO, "note from lane %d" % lane)
	board.request_note.rpc_id(1, "", Vector2(-4.0 + lane * 1.1, -0.6), "free note %d" % lane)
	# P15-10: everyone posts a notebook line at once.
	board.request_post_note.rpc_id(1, "notebook line %d" % lane)
	await _wait(2.5)
	_lr["board_has_items"] = board.items.size() >= 3
	var attributed := not board.items.is_empty()
	for iid: String in board.items:
		attributed = attributed and str(board.items[iid].get("nm", "")) != ""
	for sid: String in board.strings:
		attributed = attributed and str(board.strings[sid].get("nm", "")) != ""
	_lr["board_attribution_synced"] = attributed
	var bj := JSON.stringify(board._state())
	_lr["board_has_no_two_views"] = not (bj.contains("two_views") or bj.contains("explains") or bj.contains("witness_tells") or bj.contains("verifies"))
	_board_hash.rpc_id(1, board.state_hash())


func _client_digs(inv: Investigation, mine: Array) -> void:
	## Play one minigame by trial and error (clients never know the answer): exactly one new item must arrive.
	var target: Dictionary = {}
	for g: Dictionary in inv.digs:
		if g["action"] in ["hotspot", "reinterview"]:
			target = g
			break
	if not target.is_empty():
		_lr["minigame_unlocks_one_item"] = await _try_dig(inv, target) == 1
	_lr.merge(await _p33.play(mine))
	_lr.merge(await _p25.play(mine))
	_lr.merge(await _p26.play(mine))
	_lr.merge(_p27.keeps_quiet())


func _try_dig(inv: Investigation, g: Dictionary) -> int:
	var before := inv.evidence.size()
	var digs_before := inv.digs.size()
	for i: int in (g["options"] as Array).size():
		var st: Dictionary = inv.dig_state.get(g["id"], {})
		if st.get("done", false):
			break
		while Time.get_ticks_msec() < int(st.get("lock_until_ms", 0)):
			await _wait(0.1)
		inv.request_dig.rpc_id(1, str(g["id"]), i)
		await _wait(0.4)
		if inv.dig_state.get(g["id"], {}).get("done", false):
			break
	var t := 0.0
	while inv.evidence.size() == before and inv.digs.size() == digs_before and t < 3.0:
		await _wait(0.1)
		t += 0.1
	await _wait(0.3)
	return inv.evidence.size() - before


func _peer_with_lane(lane: int) -> int:
	for id: int in Net.players:
		if Net.color_index(id) == lane:
			return id
	return 1


# --- screenshots (dev only): --screenshot=/path/prefix [--shots=3] ----------------

func _screenshot(prefix: String, args: Dictionary) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.name != "Office":
		await _wait(0.2)
	var me := multiplayer.get_unique_id()
	while Player.find(get_tree(), me) == null:
		await _wait(0.2)
	var p := Player.find(get_tree(), me)
	await _wait(1.0)
	if args.has("style_shots"):
		await _p30.shots(prefix, _snap)
		get_tree().quit()
		return
	if args.has("p34_verdict"):
		await _p34.verdict_shots(prefix, _snap)
		get_tree().quit()
		return
	# Shot 1: spawn view over the shoulder toward the island and board.
	await _snap(prefix + "_1.png")
	# Shot 2: walk toward the board.
	p.forced_input = Vector2(0, -1)
	await _wait(0.8)
	p.forced_input = Vector2.ZERO
	await _wait(0.5)
	await _snap(prefix + "_2.png")
	# Shot 3: pick up the duck and look at the desks.
	var duck := get_tree().current_scene.get_node("Props/Duck") as Prop
	p.global_position = duck.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.0)
	await _wait(0.3)
	p.request_interact.rpc_id(1, duck.get_path())
	p.set("_yaw", 0.9)
	await _wait(0.8)
	await _snap(prefix + "_3.png")
	if args.has("loop_shots"):
		await _loop_shots(prefix)
	if args.has("p5_shots"):
		await _p5_shots(prefix)
	if args.has("p6_shots"):
		await _p6_shots(prefix)
	if args.has("p11_shots"):
		await _p11_shots(prefix, p)
	if args.has("p12_shots"):
		await _p12_shots(prefix, p)
	if args.has("p13_shots"):
		await _p13_shots(prefix, p)
	if args.has("p14_shots"):
		await _p14_shots(prefix, p)
	if args.has("p15_shots"):
		await _p15_shots(prefix, p)
	if args.has("p16_shots"):
		await _p16_shots(prefix, p)
	if args.has("p17_shots"):
		await _p17_shots(prefix, p)
	if args.has("p18_shots"):
		await _p18.shots(prefix, _snap)
	if args.has("layout_shots"):
		await _layout.shots(prefix, _snap)
	if args.has("p29_shots"):
		await _p29.shots(prefix, _snap)
	if args.has("p29b_shots"):
		await _p29.shots2(prefix, _snap)
	if args.has("desk_shots"):
		await _p29.desk_shots(prefix, _snap)
	if args.has("board_shots"):
		await _p29.board_shots(prefix, _snap)
	if args.has("p25_shots"):
		await _p25.shots(prefix, _snap)
	if args.has("p26_shots"):
		await _p26.shots(prefix, _snap)
	if args.has("p27_shots"):
		await _p27.shots(prefix, _snap)
	if args.has("p24_shots"):
		await _p24.shots(prefix, _snap)
	if args.has("p20_shots"):
		await _p20.shots(prefix, _snap)
	if args.has("p21_shots"):
		await _p21.shots(prefix, _snap)
	if args.has("p33_board"):
		await _p33.board_shots(prefix, _snap)
	if args.has("p33_desks"):
		await _p33.desks(prefix, _snap)
	if args.has("p34_caught"):
		await _p34.caught_shots(prefix, _snap)
	if args.has("p34_shots"):
		await _p34.shots(prefix, _snap)
	if args.has("p33_shots"):
		await _p33.shots(prefix, _snap)
	if args.has("p32_shots"):
		await _p32.shots(prefix, _snap)
	if args.has("p31_shots"):
		await _p31.shots(prefix, _snap, str(args["p31_shots"]))
	if args.has("p28_shots"):
		await _p28.shots(prefix, _snap, str(args["p28_shots"]))
	if args.has("p19_shots"):
		await _p19.shots(prefix, _snap)
	if args.has("perf_report"):
		await _perf_report()
	if args.has("autotest"):
		return
	get_tree().quit()


func _p6_shots(prefix: String) -> void:
	## Phase 6 look: views from around the office (position, yaw, pitch).
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	var views: Array[Array] = [
		["overview", Vector3(-8.8, 0.05, 6.0), -0.95, -0.18],
		["east", Vector3(-1.0, 0.05, 3.5), -1.35, -0.05],
		["board", Vector3(-2.0, 0.05, -1.5), 0.0, 0.05],
		["desk", Vector3(-5.2, 0.05, 4.0), 0.45, -0.35],
		["corner", Vector3(2.0, 0.05, -3.5), -0.9, 0.0],
		["waiting", Vector3(-4.6, 0.05, 3.4), 2.2, -0.2],
		["casewall", Vector3(0.0, 0.05, 2.5), PI, 0.0],
		["credenza", Vector3(-7.2, 0.05, -4.9), 0.55, -0.35],  # P6-13 board dressing
		["boardcorner", Vector3(1.6, 0.05, -5.2), -0.15, 0.3],
		["doors_west", Vector3(-6.0, 0.05, 0.0), PI / 2, -0.05],  # P9-01: closed side doors
	]
	# Phase 9: the same spots with every side door open, then a look inside each room.
	var rooms := get_tree().get_nodes_in_group("side_rooms")
	var room_views: Array[Array] = [["doors_west_open", Vector3(-6.0, 0.05, 0.0), PI / 2, -0.05]]
	for r: Node in rooms:
		var sr := r as SideRoom
		var inside := sr.to_global(Vector3(0.7, 0.05, -1.7))
		var look := sr.to_global(Vector3(5.5, 0.05, 1.2)) - inside
		room_views.append(["room_" + sr.id, inside, atan2(-look.x, -look.z), -0.12])
	for v: Array in views:
		p.global_position = v[1]
		p.set("_yaw", v[2])
		p.set("_pitch", v[3])
		await _wait(0.5)
		await _snap("%s_p6_%s.png" % [prefix, v[0]])
	for r: Node in rooms:
		(r as SideRoom).door.host_set_open(true)
	await _wait(0.8)
	for v: Array in room_views:
		p.global_position = v[1]
		p.set("_yaw", v[2])
		p.set("_pitch", v[3])
		await _wait(0.6)
		await _snap("%s_p9_%s.png" % [prefix, v[0]])
	await _p10_shots(prefix, p)
	await _p11_shots(prefix, p)
	await _p12_shots(prefix, p)
	await _p13_shots(prefix, p)


func _p13_shots(prefix: String, p: Player) -> void:
	## Phase 13 look: the Archive from the door, down the open aisle, from the top of the ladder, a squeeze, and the
	## search screen with a misfiled box (local only, nothing goes over the network).
	var ar := get_tree().current_scene.get_node("Archive") as Archive
	var room := ar.room()
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	room.door.host_set_open(true)
	ar._c_public(1, -1, 0, false)
	await _wait(1.4)
	var mouth := room.to_local(room.aisle_mouth(1))
	var shots: Array[Array] = [
		["room", Vector3(0.6, 0.05, 1.9), Vector3(4.0, 1.1, -1.0)],
		["aisle", Vector3(mouth.x + 0.1, 0.05, mouth.z), Vector3(SideRoom.STACK_X0 + 2.4, 1.3, mouth.z)],
		["desk", Vector3(3.1, 0.05, 1.0), SideRoom.ARCHIVE_DESK + Vector3(0.0, 0.7, 0.1)],
		["far", Vector3(5.6, 0.05, 1.5), Vector3(1.0, 1.3, -1.0)],
	]
	for s: Array in shots:
		var at := room.to_global(s[1])
		var look := room.to_global(s[2]) - (at + Vector3(0, 1.45, 0))
		p.global_position = at
		p.set("_yaw", atan2(-look.x, -look.z))
		p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))
		await _wait(0.7)
		await _snap("%s_p13_%s.png" % [prefix, s[0]])
	# From the ladder: the top shelf (SEP - DEC) at eye level.
	ar._c_public(1, -1, multiplayer.get_unique_id(), false)
	p.perch = room.ladder_top
	var top := room.to_global(Vector3(SideRoom.LADDER_X + 0.5, 2.15, mouth.z + 0.45)) - (room.ladder_top.global_position + Vector3(0, 1.45, 0))
	p.set("_yaw", atan2(-top.x, -top.z))
	p.set("_pitch", atan2(top.y, Vector2(top.x, top.z).length()))
	await _wait(0.7)
	await _snap("%s_p13_ladder.png" % prefix)
	p.perch = null
	# A squeeze: Financial cranked open while someone stands in Personnel (aisle 1 jams half shut).
	ar._c_public(0, 1, 0, false)
	await _wait(1.6)
	var at2 := room.to_global(Vector3(0.9, 0.05, 1.2))
	var look2 := room.to_global(Vector3(SideRoom.STACK_X0 + 1.0, 1.2, -1.0)) - (at2 + Vector3(0, 1.45, 0))
	p.global_position = at2
	p.set("_yaw", atan2(-look2.x, -look2.z))
	p.set("_pitch", atan2(look2.y, Vector2(look2.x, look2.z).length()))
	await _wait(0.5)
	await _snap("%s_p13_squeeze.png" % prefix)
	# The search screen, with a misfiled box.
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cases/case_01_prize_pumpkin.json"))
	ar._c_public(1, -1, 0, false)
	ar._c_view({"open": true, "aisles": Archive.AISLE_NAMES.duplicate(), "shelves": Archive.SHELVES.duplicate(), "boxes": c["archive"]["boxes"],
		"open_aisle": 1, "jammed": -1, "on_ladder": true, "found": false, "lock_s": 0.0,
		"last": "MISFILED! Box PR-24 holds %s. Not your file." % Archive.GAGS[Archive.FAN_MAIL]})
	var ui := get_tree().current_scene.get_node("ArchiveUI") as ArchiveUI
	ui._shelf = 2
	ui._build()
	await _wait(0.3)
	await _snap("%s_p13_search_ui.png" % prefix)
	ui.close()
	ar._c_view({})
	ar._c_public(1, -1, 0, false)


func _p12_shots(prefix: String, p: Player) -> void:
	## Phase 12 look: the room, the monitor wall as the Intel sees it (case 001 footage at the double), the review
	## screen and the keypad with the locker open (local only, nothing goes over the network).
	var cctv := get_tree().current_scene.get_node("Cctv") as Cctv
	var room: SideRoom = get_tree().get_nodes_in_group("side_rooms").filter(func(r: Node) -> bool: return (r as SideRoom).id == "cctv").front()
	room.door.host_set_open(true)
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cases/case_01_prize_pumpkin.json"))
	var cc: Dictionary = c["cctv"]
	var sus: Array = (c["suspects"] as Array).map(func(x: Dictionary) -> Dictionary: return {"id": x["id"], "name": x["name"], "look": cc["cast"][x["id"]]["look"]})
	var v := {"open": false, "window": cc["window"], "cast": cc["cast"], "feeds": cc["feeds"], "marks": cc["marks"], "suspects": sus,
		"last": "", "done": false, "lock_s": 0.0}
	cctv.local_time = float(Cctv.minutes(cc["marks"][1]))
	cctv._c_view(v)
	cctv._c_public(false, true)
	await _wait(0.6)
	var d := SideRoom.CCTV_DESK
	var shots: Array[Array] = [["room", Vector3(0.6, 0.05, -1.9), Vector3(4.2, 1.2, 0.6)], ["wall", Vector3(d.x - 0.3, 0.05, 0.1), Vector3(d.x, 1.75, SideRoom.CCTV_WALL_Z)],
		["locker", Vector3(2.6, 0.05, 0.6), Vector3(4.3, 1.1, -SideRoom.WIDTH / 2)]]
	var ui := get_tree().current_scene.get_node("CctvUI") as CctvUI
	for s: Array in shots:
		var at := room.to_global(s[1])
		var look := room.to_global(s[2]) - (at + Vector3(0, 1.6, 0))
		p.global_position = at
		p.set("_yaw", atan2(-look.x, -look.z))
		p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))
		cctv.local_time = float(Cctv.minutes(cc["marks"][1]))
		await _wait(0.7)
		await _snap("%s_p12_%s.png" % [prefix, s[0]])
	v["open"] = true
	cctv._c_view(v)
	await _wait(0.3)
	ui._on_mark()
	await _wait(0.3)
	await _snap("%s_p12_review_ui.png" % prefix)
	ui.close()
	cctv._c_keypad({"open": true, "last": "BZZT. Wrong code. The keypad sulks for a few seconds.", "unlocked": false, "lock_s": 0.0})
	ui._pad_press("3")
	ui._pad_press("1")
	await _wait(0.3)
	await _snap("%s_p12_keypad_ui.png" % prefix)
	ui.close()
	cctv._c_keypad({})
	cctv._c_view({})
	cctv._c_public(false, false)


func _p11_shots(prefix: String, p: Player) -> void:
	## Phase 11 look: the lab, the monitor as the Forensic sees it, the UV sweep screen and a foam-over (local only).
	var lab := get_tree().current_scene.get_node("ForensicsLab") as ForensicsLab
	var room: SideRoom = get_tree().get_nodes_in_group("side_rooms").filter(func(r: Node) -> bool: return (r as SideRoom).id == "forensics").front()
	room.door.host_set_open(true)
	lab._c_view({"open": false, "step": "done", "index": 3, "sample": "Blue fibres and goo from the dolly axle", "last": "",
		"lock_s": 0.0, "readout": "PIE TENT TARP", "match": 87.4, "eid": "E25"})
	await _wait(0.6)
	var b := SideRoom.LAB_BENCH
	var shots: Array[Array] = [["lab", Vector3(0.7, 0.05, -1.9), Vector3(4.0, 1.0, 1.0)], ["monitor", Vector3(2.2, 0.05, -0.9), Vector3(3.4, 1.75, 2.5)]]
	for v: Array in shots:
		var at := room.to_global(v[1])
		var look := room.to_global(v[2]) - (at + Vector3(0, 1.6, 0))
		p.global_position = at
		p.set("_yaw", atan2(-look.x, -look.z))
		p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))
		await _wait(0.6)
		if v[0] == "lab":
			lab._c_foam()
			await _wait(0.9)
		await _snap("%s_p11_%s.png" % [prefix, v[0]])
	var spec := {"open": true, "step": "uv", "index": 1, "sample": "Blue fibres and goo from the dolly axle", "lock_s": 0.0,
		"last": "Match on the slide. Next: sweep the item under the UV lamp.", "prompt": "Sweep the UV lamp over the tarp. Swab the stain a person left.",
		"spots": [{"label": "Bird dropping (glows a sad green)", "pos": [0.22, 0.35]}, {"label": "Handprint in pumpkin pulp (glows bright orange)", "pos": [0.55, 0.68]}, {"label": "Rain spots (barely glow)", "pos": [0.8, 0.3]}]}
	lab._c_view(spec)
	await _wait(0.3)
	var ui := get_tree().current_scene.get_node("ForensicsUI") as ForensicsUI
	var sweep: Control = ui.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c.has_signal("swabbed")).front()
	sweep.set("_lamp", Vector2(0.5 * sweep.size.x, 0.6 * sweep.size.y))
	sweep.queue_redraw()
	await _wait(0.3)
	await _snap("%s_p11_lab_ui.png" % prefix)
	ui.close()
	lab._c_view({})


func _p10_shots(prefix: String, p: Player) -> void:
	## Phase 10 look: a staged interview (local only, nothing goes over the network).
	var iv := get_tree().current_scene.get_node("Interrogation") as Interrogation
	var inv := get_tree().current_scene.get_node("Investigation") as Investigation
	var room: SideRoom = get_tree().get_nodes_in_group("side_rooms").filter(func(r: Node) -> bool: return (r as SideRoom).id == "interrogation").front()
	inv.suspects = ["Gordon Pike", "Wendy Hale", "Marty Bloom"]
	iv._c_public(2, true, 1)
	room.door.host_set_open(false)
	await _wait(0.8)
	var t := SideRoom.IV_TABLE
	var shots: Array[Array] = [
		["onair", Vector3(-6.4, 0.05, -3.1), PI / 2, 0.02],
		["glass", Vector3(-8.6, 0.05, -4.5), PI / 2 - 0.12, -0.1],
	]
	for v: Array in shots:
		p.global_position = v[1]
		p.set("_yaw", v[2])
		p.set("_pitch", v[3])
		await _wait(0.6)
		if v[0] == "glass":
			iv._c_observer({"name": "Marty Bloom", "phase": "question", "round": 1, "rounds": 3, "level": 0, "near": true, "signs": ["SWEATING"], "hits": 1, "need": 2, "slips": 0, "fuse": 9,
				"result": "", "by": "Josh"})
			await _wait(0.3)
		await _snap("%s_p10_%s.png" % [prefix, v[0]])
	iv._c_observer({})
	room.door.host_set_open(true)
	await _wait(0.8)
	var inside: Array[Array] = [["room", Vector3(0.9, 0.05, 2.0), Vector3(t.x + 0.5, 0.8, t.z - 0.2)], ["mirror", Vector3(5.4, 0.05, -0.6), Vector3(0.0, 1.4, 1.6)]]
	for v: Array in inside:
		var at := room.to_global(v[1])
		var look := room.to_global(v[2]) - (at + Vector3(0, 1.6, 0))
		p.global_position = at
		p.set("_yaw", atan2(-look.x, -look.z))
		p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))
		await _wait(0.6)
		await _snap("%s_p10_%s.png" % [prefix, v[0]])
	iv._c_talk({"phase": "question", "round": 1, "rounds": 3, "name": "Marty Bloom", "asked": "", "drink": "TEA", "note": "hit", "result": "", "open": true, "can_print": false,
		"choices": ["Explain the dolly tracks to the food court.", "Why was a blue tarp involved?", "Tell me about pass V-07."],
		"log": [{"who": "FIELD", "stance": "Say nothing", "text": "Where were you after the gates locked at 22:00?"},
			{"who": "SUSPECT", "text": "Home! Baking. I mean sleeping. Sleep-baking. It's a condition."}]})
	await _wait(0.5)
	await _snap("%s_p10_lead_ui.png" % prefix)
	(get_tree().current_scene.get_node("InterviewUI") as InterviewUI).close()
	iv._c_public(-1, false, 0)


func _perf_report() -> void:
	## P6-11: draw calls, objects, primitives and lights from the P6 camera spots. Run with a real renderer:
	## godot -- --host --screenshot=/tmp/x --perf_report   (headless Linux here: add --rendering-driver opengl3 under xvfb)
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	var spots: Array[Array] = [
		["overview", Vector3(-8.8, 0.05, 6.0), -0.95, -0.18],
		["board", Vector3(-2.0, 0.05, -1.5), 0.0, 0.05],
		["desk", Vector3(-5.2, 0.05, 4.0), 0.45, -0.35],
		["corner", Vector3(2.0, 0.05, -3.5), -0.9, 0.0],
	]
	var lights := 0
	var shadowed := 0
	for n: Node in get_tree().current_scene.find_children("*", "Light3D", true, false):
		lights += 1
		shadowed += 1 if (n as Light3D).shadow_enabled else 0
	var meshes := get_tree().current_scene.find_children("*", "MeshInstance3D", true, false).size()
	var report := {"mesh_instances": meshes, "lights": lights, "shadowed_lights": shadowed, "budget": PerfBudget.stats}
	for s: Array in spots:
		p.global_position = s[1]
		p.set("_yaw", s[2])
		p.set("_pitch", s[3])
		await _wait(0.6)
		report[s[0]] = {
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			"fps": int(Performance.get_monitor(Performance.TIME_FPS)),
		}
	_log("perf report: %s" % JSON.stringify(report))


func _p5_shots(prefix: String) -> void:
	## Phase 5: jammed printer, ringing phone, fire drill with sprinklers, coffee steam, ghost look.
	var d := _director()
	var dist := get_tree().current_scene.get_node("Distractions") as Distractions
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	d._t = {"panel": 0.3, "group": 0.3, "briefing": 1.0, "swap": 0.5, "investigation": 120.0, "results": 6.0}
	d.request_propose("case_01")
	await _await_state(Session.State.INVESTIGATION, 8.0)
	await _wait(0.5)
	dist.host_jam(1)
	dist.host_fix_press(1)
	p.global_position = Vector3(3.4, 0.05, -4.0)
	p.set("_yaw", -0.6)
	p.set("_pitch", -0.2)
	await _wait(0.6)
	await _snap(prefix + "_p5_jam.png")
	while dist.jammed:
		dist.host_fix_press(1)
	dist.host_ring(1)
	p.global_position = Vector3(-4.6, 0.05, 3.6)
	p.set("_yaw", 0.75)
	p.set("_pitch", -0.35)
	await _wait(0.6)
	await _snap(prefix + "_p5_phone.png")
	dist.host_answer(1, 0.0)
	await _wait(0.4)
	await _snap(prefix + "_p5_tip.png")
	dist.host_brew(1)
	p.global_position = Vector3(-8.2, 0.05, 4.8)
	p.set("_yaw", 2.42)
	p.set("_pitch", -0.15)
	await _wait(1.5)
	await _snap(prefix + "_p5_coffee.png")
	dist.host_fire_drill()
	p.global_position = Vector3(2.0, 0.05, 1.0)
	p.set("_yaw", -2.3)
	p.set("_pitch", -0.1)
	await _wait(1.2)
	await _snap(prefix + "_p5_drill.png")
	await _wait(0.5)


func _loop_shots(prefix: String) -> void:
	## Solo host only: folder, wardrobe, reveal panel, group panel, briefing, results.
	var d := _director()
	var ui := get_tree().current_scene.get_node("LobbyUI")
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	d._t = {"panel": 1.2, "group": 1.5, "briefing": 3.0, "swap": 2.0, "investigation": 40.0, "results": 6.0}
	ui.call("open_folder", d.catalog[5])
	await _wait(0.4)
	await _snap(prefix + "_folder.png")
	ui.call("close_folder")
	ui.call("open_wardrobe")
	await _wait(0.6)
	await _snap(prefix + "_wardrobe.png")
	ui.get("_wardrobe").call("close")
	p.global_position = Vector3(-8.6, 0.05, 6.0)
	p.set("_yaw", -0.95)
	p.set("_pitch", -0.12)
	await _wait(0.4)
	await _snap(prefix + "_overview.png")
	p.global_position = Vector3(-4.0, 0.05, 0.3)
	p.set("_yaw", 1.75)
	p.set("_pitch", 0.0)
	await _wait(0.4)
	await _snap(prefix + "_doors.png")
	p.global_position = Vector3(-4.6, 0.05, 0.4)
	p.set("_yaw", -2.2)
	await _wait(0.4)
	await _snap(prefix + "_desks.png")
	d.request_propose("case_06")
	await _wait(0.9)
	await _snap(prefix + "_reveal.png")
	await _wait(1.0)
	await _snap(prefix + "_group.png")
	await _await_state(Session.State.BRIEFING, 4.0)
	await _wait(0.4)
	await _snap(prefix + "_briefing.png")
	await _await_state(Session.State.INVESTIGATION, 5.0)
	await _wait(0.5)
	var station := get_tree().current_scene.get_node("StationUI")
	station.call("open", Roles.INTEL)
	await _wait(0.2)
	station.call("_show_tool", "access_logs")
	station.set("_search", "07:")
	station.call("_refresh_viewer")
	await _wait(0.3)
	await _snap(prefix + "_station_intel.png")
	var inv := get_tree().current_scene.get_node("Investigation") as Investigation
	inv.request_print(str(station.get("_item")["id"]))
	station.call("close")
	station.call("open", Roles.FORENSIC)
	for e: Dictionary in inv.evidence:
		if e["tool"] == "print_compare":
			for i: int in 3:
				inv.request_compare(str(e["id"]), i)
	await _wait(0.4)
	await _snap(prefix + "_station_forensic.png")
	station.call("close")
	await _p34.window_shots(prefix, _snap)
	# P3B minigame screens (the solo host borrows every role for the photos).
	inv._roles[1] = Roles.ALL.duplicate()
	inv.digs = (d._current["digs"] as Array).filter(func(g: Dictionary) -> bool: return not g.has("requires")).map(func(g: Dictionary) -> Dictionary: return inv._sanitize_dig(g))
	station.call("open", Roles.LEAD)
	await _wait(0.3)
	station.call("_show_tool", "suspect_files", "D1")
	await _wait(0.3)
	await _snap(prefix + "_dig_interview.png")
	station.call("close")
	station.call("open", Roles.FORENSIC)
	station.call("_show_tool", "print_compare", "D5")
	await _wait(0.3)
	await _snap(prefix + "_dig_lift.png")
	station.call("_show_tool", "evidence_exam", "D6")
	await _wait(0.3)
	await _snap(prefix + "_dig_hotspot.png")
	station.call("close")
	station.call("open", Roles.FIELD)
	station.call("_show_tool", "scene_photos", "J8")
	await _wait(0.3)
	await _snap(prefix + "_scene_visit.png")
	station.call("close")
	station.call("open", Roles.INTEL)
	station.call("_show_tool", "money_records", "J3")
	await _wait(0.3)
	await _snap(prefix + "_dig_money.png")
	station.call("close")
	# Phase 4: a board with pins, strings, a flagged contradiction, notes, a stamped theory and the ruler.
	var board := inv.board_node()
	var ev: Dictionary = {}
	for e: Dictionary in d._current["evidence"]:
		ev[e["id"]] = e
	var pin := func(eid: String, pos: Vector2) -> String:
		var e: Dictionary = ev[eid]
		return board._add_item(1, {"title": e["title"], "text": e["body"], "kind": e["kind"], "stamp": e.get("timestamp", ""), "eid": eid, "role": Roles.NAMES[e["role"]]}, pos)
	var k: String = pin.call("E01", Vector2(-3.4, 0.15))
	var w: String = pin.call("E12", Vector2(4.0, 0.0))
	var can: String = pin.call("E09", Vector2(-1.4, 0.35))
	var led: String = pin.call("E06", Vector2(0.6, 0.3))
	var cam: String = pin.call("E04", Vector2(2.4, 0.0))
	var mug := board._add_item(1, {"title": "SUSPECT: Kevin Pham", "text": "Age 9. Paperboy.", "kind": "mugshot", "stamp": "Paper route 3", "eid": "", "role": "Briefing"}, Vector2(-4.4, 0.4))
	var th := board._add_item(1, {"title": "THEORY", "text": "Kevin hid Mittens to collect the reward", "kind": "theory", "stamp": "", "eid": "", "role": ""}, Vector2(-2.4, -0.55))
	board.host_string(1, k, w, "contradicts")
	board.host_string(1, can, k, "supports")
	board.host_string(1, led, mug, "linked")
	board.host_string(1, th, can, "supports")
	board.host_string(1, cam, led, "supports")
	board.host_note(1, k, Vector2.ZERO, "Says he delivered papers. Did he?")
	board.host_note(1, "", Vector2(1.2, -0.6), "Who buys tuna by the case?")
	board.host_move(1, cam, Vector2(2.4, 0.0), true)
	await _wait(0.6)
	var bui := get_tree().current_scene.get_node("BoardUI")
	bui.call("open", board)
	board._c_cursor(99, Vector2(-0.4, -0.2), true)
	await _wait(1.0)
	await _snap(prefix + "_board_closeup.png")
	bui.set("_dist", 4.4)
	bui.call("_update_camera")
	await _wait(0.4)
	await _snap(prefix + "_board_full.png")
	bui.call("close")
	board._c_cursor(99, Vector2.ZERO, false)
	await _wait(3.5)
	p.global_position = (get_tree().current_scene.get_node("Printer") as Node3D).global_position * Vector3(1, 0, 1) + Vector3(-0.3, 0.05, 2.0)
	p.set("_yaw", 0.0)
	p.set("_pitch", -0.6)
	await _wait(0.8)
	await _snap(prefix + "_printer.png")
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		if (n as Sheet).data.get("kind", "") != "mugshot" and (n as Sheet).data.get("kind", "") != "freebie":
			ui.call("toggle_reader", n)
			break
	await _wait(0.3)
	await _snap(prefix + "_reader.png")
	ui.call("toggle_reader", null)
	p.global_position = Vector3(0, 0.05, 1.3)
	p.set("_yaw", 0.0)
	p.set("_pitch", -0.7)
	await _wait(0.5)
	await _snap(prefix + "_island.png")
	var sol: Dictionary = d._current["solution"]
	var picks := {}
	for field: String in ["who", "how", "why"]:
		for token: String in inv._tokens[field]:
			if inv._tokens[field][token] == (sol[field] if field != "why" else "W3"):
				picks[field] = token
	inv.request_final(picks)
	await _wait(1.0)
	await _snap(prefix + "_final.png")
	await _await_state(Session.State.RESULTS, 6.0)
	await _wait(1.0)
	await _wait(0.4)
	await _snap(prefix + "_results.png")
	d.request_continue()
	await _await_state(Session.State.LOBBY, 3.0)
	p.global_position = Vector3(0, 0.05, 2.0)
	p.set("_yaw", PI)
	p.set("_pitch", 0.05)
	await _wait(0.5)
	await _snap(prefix + "_casewall.png")


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	_log("saved %s" % path)


# --- Phase 5: distractions and office ghosts ----------------------------------------------

func _host_distraction_checks(inv: Investigation, d: Director) -> void:
	_log("distraction checks")
	var dist := get_tree().current_scene.get_node("Distractions") as Distractions
	var peers: Array = d.roles.keys()
	peers.sort()
	var a: int = _phone_target()
	var b: int = peers[0] if peers[0] != a else peers[peers.size() - 1]
	_host_checks["director_quiet_in_autotest"] = not dist.auto and dist.fired.is_empty()
	# The live director fires on its own when it's due.
	dist._st["team_i"] = 99  # (the team events are tested on their own)
	dist._st["next"] = 0.0
	dist._start_ms = Time.get_ticks_msec() - int(dist._total_s * 500)  # half time
	dist.auto = true
	await _wait(0.3)
	dist.auto = false
	_host_checks["director_fires_live"] = dist.fired.size() == 1 and int(dist.fired[0]["target"]) in peers
	_p19.clear()
	await _wait(0.3)
	# P5-02: printer jam blocks the queue; 6 solo presses, fewer with a helper.
	dist.host_jam(a)
	var sheets_before := get_tree().get_nodes_in_group("sheets").size()
	inv._enqueue({"title": "JAM TEST", "text": "", "kind": "theory", "stamp": "", "eid": "", "role": ""})
	await _wait(0.5)
	_host_checks["jam_blocks_printer"] = get_tree().get_nodes_in_group("sheets").size() == sheets_before
	var solo_presses := 0
	while dist.jammed and solo_presses < 20:
		dist.host_fix_press(a)
		solo_presses += 1
	_host_checks["jam_takes_6_solo_presses"] = solo_presses == Distractions.JAM_PRESSES
	await _wait(0.6)
	_host_checks["printer_resumes_after_jam"] = get_tree().get_nodes_in_group("sheets").size() == sheets_before + 1
	dist.host_jam(a)
	var duo_presses := 0
	while dist.jammed and duo_presses < 20:
		dist.host_fix_press(a if duo_presses % 2 == 0 else b)
		duo_presses += 1
	_host_checks["jam_faster_with_helper"] = a == b or duo_presses <= 4
	# P5-05: coffee: 5 s brew, then instant jam fixes and +10% speed.
	dist.host_brew(a)
	await _wait(Distractions.BREW_SECONDS * d.lab_scale() + 0.4)
	_host_checks["coffee_caffeinates"] = dist.is_caffeinated(a) and is_equal_approx(Player.find(get_tree(), a).speed_mult, Distractions.CAFFEINE_SPEED)
	dist.host_jam(b)
	dist.host_fix_press(a)
	_host_checks["coffee_fixes_jam_instantly"] = not dist.jammed
	# P5-03: the phone rings for a named player; only whoever answers hears the call.
	dist.host_ring(a)
	var phone := get_tree().current_scene.get_node("Telephone") as Node3D
	_host_checks["phone_muffles_nearby_voices"] = dist.phone_ringing and dist.voice_muffled_near_phone(phone.global_position + Vector3(1, 0, 0)) \
		and not dist.voice_muffled_near_phone(phone.global_position + Vector3(8, 0, 0))
	var tip := dist.host_answer(a, 0.0)
	dist.host_ring(a)
	var joke := dist.host_answer(a, 0.9)
	_host_checks["phone_tip_or_joke"] = tip == "tip" and joke == "joke" and not dist.phone_ringing
	# P5-04: fire drill: stations lock, and whoever misses the assembly point loses a sheet.
	var me := Player.find(get_tree(), 1)
	var my_paper := func() -> int:
		var t := 0
		for r: String in d.roles[1]:
			t += int(inv.paper[r])
		return t
	var paper0: int = my_paper.call()
	var home := me.global_position
	me.global_position = Vector3(-8.0, 0.05, -5.0)
	dist.host_fire_drill()
	await _wait(0.1)
	_host_checks["drill_locks_stations"] = dist.stations_locked() and not inv._open()
	await _wait(Distractions.DRILL_SECONDS * d.lab_scale() + 0.3)
	var paper1: int = my_paper.call()
	_host_checks["drill_costs_late_paper"] = paper1 == maxi(0, paper0 - 1) and dist.drill_late(1)
	await _wait(maxf(0.0, (Distractions.LOCK_SECONDS - Distractions.DRILL_SECONDS) * d.lab_scale()) + 0.2)
	me.global_position = Distractions.ASSEMBLY_POINT + Vector3(0, 0.05, 0)
	dist.host_fire_drill()
	await _wait(Distractions.DRILL_SECONDS * d.lab_scale() + 0.3)
	_host_checks["drill_spares_the_punctual"] = my_paper.call() == paper1 and not dist.drill_late(1)
	await _wait(Distractions.LOCK_SECONDS * d.lab_scale())
	_host_checks["stations_unlock_after_drill"] = not dist.stations_locked()
	me.global_position = home  # back within reach of the board for the later checks
	await _wait(0.5)


func _host_interrogation_checks(inv: Investigation, d: Director) -> void:
	## Phase 10 and P26-03 (case 001, host is in Field): one interview, observer behind the glass, crack unlocks a hidden
	## Field statement, transcript costs 1 paper, and the script's tells only ever reach teammates at the glass.
	var iv := get_tree().current_scene.get_node("Interrogation") as Interrogation
	var room: SideRoom = get_tree().get_nodes_in_group("side_rooms").filter(func(r: Node) -> bool: return (r as SideRoom).id == "interrogation").front()
	_host_checks["interrogation_room_open_for_case"] = room.host_may_open(Player.find(get_tree(), 1))
	d._deadline_ms += 20000  # the --fast case timer is short; keep it running through the interview
	var held: Array = inv._roles.get(1, [])
	var seat: Array = d.roles.get(1, [])
	var leads := get_tree().current_scene.get_node("Leads") as Leads
	var told := leads.sent_log.size()
	for who: Dictionary in [inv._roles, d.roles, iv._roles]:
		if not Roles.FIELD in who.get(1, []):
			who[1] = (who.get(1, []) as Array) + [Roles.FIELD]
	var t := 0.0
	while iv.host_observers().is_empty() and t < 6.0 and Net.players.size() > 1:
		await _wait(0.2)
		t += 0.2
	var me := Player.find(get_tree(), 1)
	me.global_position = room.to_global(SideRoom.IV_TABLE + Vector3(-1.3, 0.05, -0.6))
	await _wait(0.3)
	for peer: int in Net.players:
		if peer != 1:
			iv.host_open(peer)  # not in Field, or not in the room: refused
	iv.host_open(1)
	_host_checks["interview_opens_for_field_only"] = iv.talk_view.get("phase", "") == "pick" and iv.talk_views_sent.keys() == [1]
	var tapped := [false]
	iv.glass_tapped.connect(func(_n: String) -> void: tapped[0] = true, CONNECT_ONE_SHOT)
	var culprit := -1
	for i: int in (d._current["suspects"] as Array).size():
		if d._current["suspects"][i]["id"] == d._current["solution"]["who"]:
			culprit = i
	iv.request_pick(culprit)
	await _wait(0.4)
	_host_checks["suspect_stand_in_seated"] = room.stand_in.visible and iv.on_air
	var chart := {}
	for ch: Dictionary in MiniGames.of(self)._pages["nerves"]:  # P33-14: what the Lead would read out
		chart[ch["which"][0]] = ch
	var lead_right := true
	while iv.talk_view["phase"] == "question":
		var hurts: Array = iv.host_round_answer()
		var nerves := iv._nerves()
		var said := MiniGame.of("nerves").left([chart[iv.talk_view["drink"]]], {"page": iv.talk_view["drink"], "signs": nerves["signs"]}, MiniGames.of(self).facts)
		lead_right = lead_right and said == [hurts[0] * 3 + hurts[1]]
		iv.request_point(hurts[0])
		await _wait(0.2)
		iv.request_question(hurts[0])
		iv.request_stance(hurts[1])
		await _wait(0.2)
	_host_checks["interview_chart_gives_the_question_and_the_way"] = lead_right
	var crack := iv.host_debug_crack_id(culprit)
	_host_checks["interview_crack_unlocks_hidden_statement"] = iv.host_result() == "cracked" and crack in inv.unlocked_ids() and (inv.sent_ids.get(1, []) as Array).has(crack)
	iv.request_pick(0)
	_host_checks["one_interview_per_case"] = iv.talk_view.get("phase", "") == "done"
	var obs: Array = iv.tells_sent.keys()
	var tells_ok := not obs.is_empty() or Net.players.size() == 1
	for peer: int in obs:
		tells_ok = tells_ok and peer != 1 and not d.is_ghost(peer) and not (d.roles.get(peer, []) as Array).is_empty()
	_host_checks["tells_only_to_teammates_at_glass"] = tells_ok and iv.talk_views_sent.keys() == [1]
	if not obs.is_empty():
		iv.host_tap(obs[0])
		await _wait(0.2)
		_host_checks["glass_tap_reaches_field"] = tapped[0]
	var before := int(inv.paper[Roles.FIELD])
	iv.request_print_transcript()
	iv.request_print_transcript()
	await _wait(0.2)
	_host_checks["transcript_costs_one_paper_once"] = int(inv.paper[Roles.FIELD]) == before - 1 and before > 0
	for who: Dictionary in [inv._roles, iv._roles]:
		who[1] = held
	d.roles[1] = seat
	leads.sent_log = leads.sent_log.slice(0, told)  # leads for the seat the host only borrowed
	(leads._leads.get(1, []) as Array).clear()
	me.global_position = Vector3(0, 0.05, 3.5)


func _host_forensics_checks(inv: Investigation, d: Director) -> void:
	## Phase 11 (case 001): the Forensic runs the 3-step lab; wrong picks lock, a wrong reagent order foams over,
	## the finish unlocks the hidden lab item for Forensic holders only, and no one else ever gets the lab screen.
	var lab := get_tree().current_scene.get_node("ForensicsLab") as ForensicsLab
	var room: SideRoom = get_tree().get_nodes_in_group("side_rooms").filter(func(r: Node) -> bool: return (r as SideRoom).id == "forensics").front()
	d._deadline_ms += 15000
	_host_checks["forensics_lab_open_for_case"] = room.host_may_open(Player.find(get_tree(), 1)) and lab.host_available()
	var fpeer := -1
	var other := -1
	for peer: int in d.roles:
		if Roles.FORENSIC in d.roles[peer]:
			fpeer = peer
		elif other == -1:
			other = peer
	var spec: Dictionary = d._current["forensics_lab"]
	var mans := int(spec["microscope"]["answer"])
	if other != -1:
		lab.host_microscope(other, mans)  # not the Forensic: ignored
	lab.host_microscope(fpeer, (mans + 1) % 3)  # wrong: locks
	lab.host_microscope(fpeer, mans)  # still locked: ignored
	_host_checks["lab_wrong_pick_locks"] = lab.host_step() == 0
	await _wait(WAIT_LAB)
	lab.host_microscope(fpeer, mans)
	lab.host_uv(fpeer, int(spec["uv"]["answer"]))
	var want: Array = spec["reagents"]["order"]
	lab.host_reagents(fpeer, [want[1], want[0], want[2]])  # foams over
	_host_checks["lab_wrong_order_foams"] = lab.host_step() == 2
	await _wait(WAIT_LAB * 2.0)
	lab.host_reagents(fpeer, want)
	await _wait(0.3)
	var eid: String = spec["unlocks"]
	var only_forensic := lab.host_step() == 3 and eid in inv.unlocked_ids()
	for peer: int in inv.sent_ids:
		if eid in (inv.sent_ids[peer] as Array):
			only_forensic = only_forensic and Roles.FORENSIC in d.roles.get(peer, [])
	_host_checks["lab_sequence_unlocks_for_forensic_only"] = only_forensic and (inv.sent_ids.get(fpeer, []) as Array).has(eid)
	var views_ok := not lab.views_sent.is_empty()
	for peer: int in lab.views_sent:
		views_ok = views_ok and Roles.FORENSIC in d.roles.get(peer, []) and not d.is_ghost(peer)
	_host_checks["lab_screen_only_to_forensic"] = views_ok
	_host_checks["lab_one_sample_per_case"] = (func() -> bool:
		lab.host_microscope(fpeer, mans)
		return lab.host_step() == 3).call()


const WAIT_LAB: float = 0.8  # 10 s lock x the --fast lab scale (0.05), plus slack


func _host_cctv_checks(inv: Investigation, d: Director) -> void:
	## Phase 12 (case 001): the Intel marks the double (wrong mark or wrong person locks the tape), the right one
	## unlocks the hidden CCTV item for Intel holders only; a wrong locker code buzzes and locks, the right one opens
	## the locker and unlocks the second item; footage and keypad only ever go to the Intel; answers never leave.
	var cctv := get_tree().current_scene.get_node("Cctv") as Cctv
	var room: SideRoom = get_tree().get_nodes_in_group("side_rooms").filter(func(r: Node) -> bool: return (r as SideRoom).id == "cctv").front()
	d._deadline_ms += 15000
	_host_checks["cctv_room_open_for_case"] = room.host_may_open(Player.find(get_tree(), 1)) and cctv.host_available()
	var ipeer := -1
	var other := -1
	for peer: int in d.roles:
		if Roles.INTEL in d.roles[peer]:
			ipeer = peer
		elif other == -1:
			other = peer
	var spec: Dictionary = d._current["cctv"]
	var mark := int(spec["answer"]["mark"])
	var who := str(spec["answer"]["who"])
	var wrong_who: String = (d._current["suspects"] as Array).map(func(x: Dictionary) -> String: return x["id"]).filter(func(x: String) -> bool: return x != who).front()
	if other != -1:
		cctv.host_mark(other, mark, who)  # not the Intel: ignored
		cctv.host_open_keypad(other)
	_host_checks["cctv_ignores_non_intel"] = not cctv.scrub_done and not cctv.views_sent.has(other)
	cctv.host_mark(ipeer, (mark + 1) % 3, who)  # wrong frame: locks
	cctv.host_mark(ipeer, mark, who)  # still locked: ignored
	_host_checks["cctv_wrong_mark_locks"] = not cctv.scrub_done
	await _wait(WAIT_LAB)
	cctv.host_mark(ipeer, mark, wrong_who)  # right frame, wrong person: locks too
	cctv.host_mark(ipeer, mark, who)
	_host_checks["cctv_wrong_person_locks"] = not cctv.scrub_done
	await _wait(WAIT_LAB)
	cctv.host_mark(ipeer, mark, who)
	var code := str(spec["locker"]["code"])
	cctv.host_code(ipeer, "000" if code != "000" else "111")
	cctv.host_code(ipeer, code)  # still buzzing: ignored
	_host_checks["cctv_wrong_code_locks"] = cctv.scrub_done and not cctv.locker_open
	await _wait(WAIT_LAB)
	cctv.host_code(ipeer, code)
	await _wait(0.3)
	var only_intel := cctv.scrub_done and cctv.locker_open
	for eid: String in [str(spec["unlocks"]), str(spec["locker"]["unlocks"])]:
		only_intel = only_intel and eid in inv.unlocked_ids() and (inv.sent_ids.get(ipeer, []) as Array).has(eid)
		for peer: int in inv.sent_ids:
			if eid in (inv.sent_ids[peer] as Array):
				only_intel = only_intel and Roles.INTEL in d.roles.get(peer, [])
	_host_checks["cctv_unlocks_for_intel_only"] = only_intel
	var views_ok := not cctv.views_sent.is_empty()
	for peer: int in cctv.views_sent:
		views_ok = views_ok and Roles.INTEL in d.roles.get(peer, []) and not d.is_ghost(peer)
	_host_checks["cctv_footage_only_to_intel"] = views_ok
	_host_checks["cctv_clue_is_other_roles_item"] = (func() -> bool:
		for e: Dictionary in d._current["evidence"]:
			if e["id"] == spec["locker"]["clue"]:
				return e["role"] != Roles.INTEL and str(e["body"]).contains(code)
		return false).call()


func _host_archive_checks(inv: Investigation, d: Director) -> void:
	## Phase 13 (case 001): any role can search the Archive; cranking an aisle shut on someone squeezes them for 3 s;
	## the top shelf needs the rolling ladder; a wrong box locks; the right box unlocks the file for the aisle's role
	## only; the search screen never goes to anyone but role holders, and the answer never leaves the host.
	## Remote players are moved on the host only for the length of one call (their own peer owns their position).
	var ar := get_tree().current_scene.get_node("Archive") as Archive
	var room := ar.room()
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	d._deadline_ms += 15000
	_host_checks["archive_room_open_for_case"] = room.host_may_open(me) and ar.host_available()
	var viewers := room.host_viewers()
	_host_checks["archive_any_role_can_search"] = viewers.size() == d.roles.size() and viewers.all(func(p: int) -> bool: return not d.is_ghost(p))
	var spec: Dictionary = d._current["archive"]
	var file_role: String = Archive.AISLE_ROLES[str(spec["aisle"])]
	var other := -1  # someone who does NOT get the file, to prove any role can fetch it
	for peer: int in d.roles:
		if peer != 1 and not (file_role in d.roles[peer]):
			other = peer
	var inside := room.to_global(Vector3(1.4, 0.05, 0.6))
	if other != -1:
		var op := Player.find(get_tree(), other)
		var was := op.global_position
		ar.host_use_stacks(other)  # still in the office: ignored
		var ignored := not ar.views_sent.has(other)
		op.global_position = inside
		ar.host_use_stacks(other)
		op.global_position = was
		_host_checks["archive_any_role_can_search"] = _host_checks["archive_any_role_can_search"] and ignored and ar.views_sent.has(other)
	# P13-04: squeeze. The host stands in the open aisle and cranks another one open (a remote victim would get
	# popped into the Archive on its own screen, which would upset that client's own checks).
	me.global_position = inside
	await _wait(0.1)
	ar.host_crank(1, 1)
	me.global_position = room.to_global(Vector3(SideRoom.STACK_X0 + 0.8, 0.05, SideRoom.aisle_center(1, -1)))
	await _wait(0.1)
	ar.host_crank(1, 0)
	var victim := 1
	_host_checks["archive_crank_squeezes"] = ar.open_aisle == 0 and ar.jam_aisle == 1 and victim in ar.last_squeezed
	await _wait(Archive.STUCK_S + 0.4)
	_host_checks["archive_squeeze_lets_go"] = ar.jam_aisle == -1
	me.global_position = inside
	await _wait(0.1)
	var aisle := Archive.AISLES.find(str(spec["aisle"]))
	var shelf := Archive.shelf_of(str(spec["date"]))
	var right := (spec["boxes"] as Array).find(spec["box"])
	ar.host_crank(1, aisle)
	if shelf == Archive.TOP_SHELF:
		ar.host_pick(1, aisle, shelf, right)
		_host_checks["archive_top_shelf_needs_ladder"] = not ar.file_found and str(ar._last.get(1, "")).contains("ladder")
		ar.host_ladder(1)
		await _wait(0.3)
		_host_checks["archive_ladder_ride"] = ar.ladder_peer == 1 and me.perch == room.ladder_top
	ar.host_pick(1, (aisle + 1) % 3, shelf, right)  # a shut aisle: refused, no lock
	ar.host_pick(1, aisle, shelf, (right + 1) % 3)  # wrong box: locks
	ar.host_pick(1, aisle, shelf, right)  # still locked: ignored
	_host_checks["archive_wrong_box_locks"] = not ar.file_found and ar.picks_seen == 1
	await _wait(Archive.WRONG_LOCK_S * d.lab_scale() + 0.3)
	ar.host_pick(1, aisle, shelf, right)
	await _wait(0.3)
	var eid := str(spec["unlocks"])
	var only_role := ar.file_found and eid in inv.unlocked_ids()
	for peer: int in inv.sent_ids:
		if eid in (inv.sent_ids[peer] as Array):
			only_role = only_role and file_role in d.roles.get(peer, [])
	for peer: int in d.roles:
		if file_role in d.roles[peer]:
			only_role = only_role and (inv.sent_ids.get(peer, []) as Array).has(eid)
	_host_checks["archive_unlocks_for_aisle_role_only"] = only_role
	var gags := 0
	for a: int in 3:
		for sh: int in 3:
			for b: int in 3:
				gags += 1 if absi(hash([ar._gag_seed, a, sh, b])) % 3 == 0 else 0
	_host_checks["archive_has_misfiled_gags"] = gags > 0
	if ar.ladder_peer == 1:
		ar.host_ladder(1)
		await _wait(0.3)
	_host_checks["archive_ladder_climb_down"] = ar.ladder_peer == 0 and me.perch == null
	var views_ok := not ar.views_sent.is_empty()
	for peer: int in ar.views_sent:
		views_ok = views_ok and peer in viewers
	_host_checks["archive_screen_only_to_role_holders"] = views_ok
	_host_checks["archive_clue_is_other_roles_item"] = (func() -> bool:
		for e: Dictionary in d._current["evidence"]:
			if e["id"] == spec["clue"]:
				return e["role"] != file_role and str(e["body"]).contains(str(spec["box"])) and str(e["body"]).contains(str(spec["date"]))
		return false).call()
	me.global_position = home
	await _wait(0.2)


func _host_ghost_checks(inv: Investigation, d: Director) -> void:
	_log("ghost window")  # the test script starts a late joiner when it sees this line
	var t := 0.0
	while Net.players.size() < _expect + 1 and t < 20.0:
		await _wait(0.2)
		t += 0.2
	var ghost := -1
	for id: int in Net.players:
		if not d.roles.has(id):
			ghost = id
	_host_checks["ghost_joined_mid_case"] = ghost != -1 and d.is_ghost(ghost)
	if ghost == -1:
		return
	var voice := get_tree().current_scene.get_node("Voice") as VoiceChat
	var heard := voice.packets_received
	await _wait(1.5)
	_host_checks["sheets_filtered_for_ghost"] = Sheet._ghost_now(d, ghost) and not get_tree().get_nodes_in_group("sheets").is_empty()
	var comms := get_tree().current_scene.get_node("Comms") as Comms
	comms.line_added.connect(func(who: int, _n: String, _c: int, _t: String) -> void:
		if who == ghost:
			_host_checks["ghost_chat_not_relayed"] = false)
	_host_checks["ghost_chat_not_relayed"] = not comms.can_talk(ghost)
	comms.host_say(1, "Can the ghost read this?")
	_host_checks["ghost_got_no_evidence"] = not inv.sent_ids.has(ghost)
	var ar := get_tree().current_scene.get_node("Archive") as Archive
	var gp := Player.find(get_tree(), ghost)
	if gp:
		var was := gp.global_position
		gp.global_position = ar.room().to_global(Vector3(1.4, 0.05, 0.6))
		ar.host_use_stacks(ghost)  # P13: ghosts can't search the Archive
		gp.global_position = was
	_host_checks["ghost_got_no_archive_screen"] = not ar.views_sent.has(ghost)
	var board := inv.board_node()
	_host_checks["ghost_cannot_touch_board"] = board.host_note(ghost, "", Vector2.ZERO, "boo") == ""
	# P14-06/07: ghosts get a haunt bingo card (3 pranks, text only) and never a lead or a request slip.
	var leads := get_tree().current_scene.get_node("Leads") as Leads
	var dist := get_tree().current_scene.get_node("Distractions") as Distractions
	var no_leads := not leads.host_give_lead(ghost) and leads.host_slip(ghost, Roles.LEAD, 0, "s0") == ""
	for entry: Dictionary in leads.sent_log:
		no_leads = no_leads and int(entry["peer"]) != ghost
	_host_checks["ghost_gets_no_leads_or_slips"] = no_leads
	var cards: Array = dist.bingo_sent.get(ghost, [])
	var bingo_ok := not cards.is_empty() and (cards[0] as Array).size() == 3
	var titles: Array = (d._current["evidence"] as Array).map(func(e: Dictionary) -> String: return str(e["title"]))
	for card: Array in cards:
		for sq: Dictionary in card:
			bingo_ok = bingo_ok and sq.keys().size() == 2 and sq.has("text") and sq.has("done") and not titles.has(sq["text"])
	_host_checks["ghost_bingo_card_has_no_case_data"] = bingo_ok
	_host_checks.merge(await _p19.host_ghost_run(ghost))
	t = 0.0
	while _ghost_r.is_empty() and t < 15.0:
		await _wait(0.2)
		t += 0.2
	_host_checks["ghost_voice_not_relayed"] = voice.packets_received == heard


@rpc("any_peer", "reliable")
func _ghost_report(result: Dictionary) -> void:
	if multiplayer.is_server():
		_ghost_r.merge(result, true)


func _run_ghost() -> void:
	## A late joiner: arrives mid-case and must be an office ghost with no evidence at all.
	var me := multiplayer.get_unique_id()
	var d := _director()
	while (Player.find(get_tree(), me) == null or d.roles.is_empty()) and not _timed_out():
		await _wait(0.2)
	await _wait(1.0)
	var r := {}
	var scene := get_tree().current_scene
	var inv := scene.get_node("Investigation") as Investigation
	var board := scene.get_node("InvestigationBoard") as InvestigationBoard
	var dist := scene.get_node("Distractions") as Distractions
	var p := Player.find(get_tree(), me)
	r["ghost_is_ghost"] = d.is_ghost(me) and p.ghost
	r["ghost_no_evidence_or_minigames"] = inv.evidence.is_empty() and inv.digs.is_empty()
	r["ghost_received_no_sheets"] = get_tree().get_nodes_in_group("sheets").is_empty()
	r["ghost_board_empty"] = board.items.is_empty() and board.notes.is_empty() and board.strings.is_empty()
	(scene.get_node("Voice") as VoiceChat).send_packet(PackedByteArray([6, 6, 6, 6, 6, 6, 6, 6]))
	r.merge(await _p17.ghost_run())
	r.merge(_p29.ghost_run())
	r.merge(_p24.ghost_run())
	r.merge(_p25.ghost_run())
	r.merge(_p27.keeps_quiet(true))
	r.merge(await _p28.ghost_run())
	var prop := scene.get_node("Props/Mug1") as Prop
	p.global_position = prop.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.0)
	await _wait(0.5)
	p.request_interact.rpc_id(1, prop.get_path())
	await _wait(0.6)
	r["ghost_possesses_prop"] = prop.holder_id == me
	p.request_release.rpc_id(1, Vector3(0, 0.3, 1).normalized(), true)
	await _wait(0.6)
	p.request_interact.rpc_id(1, prop.get_path())
	await _wait(0.6)
	r["ghost_possess_has_cooldown"] = prop.holder_id != me and dist.my_ghost_cooldown("possess") > 0.0
	var chair := scene.get_node("OpenDesk/Chair") as Node3D
	p.global_position = chair.global_position + Vector3(0, 0.05, 1.2)
	await _wait(0.4)
	dist.request_ghost_action.rpc_id(1, "rattle", chair.get_path())
	dist.request_ghost_action.rpc_id(1, "flicker", NodePath())
	await _wait(0.5)
	r["ghost_rattle_and_flicker"] = dist.my_ghost_cooldown("rattle") > 0.0 and dist.my_ghost_cooldown("flicker") > 0.0
	var leads := scene.get_node("Leads") as Leads
	r["ghost_has_bingo_card"] = dist.my_bingo.size() == 3
	r["ghost_bingo_flicker_square_done"] = dist.my_bingo.any(func(sq: Dictionary) -> bool: return str(sq["text"]).contains("Flicker") and sq["done"])
	r["ghost_no_leads_or_slips"] = leads.my_leads.is_empty() and leads.my_slips.is_empty()
	_ghost_report.rpc_id(1, r)
	d.results_shown.connect(func(res: Dictionary) -> void:
		_ghost_report.rpc_id(1, {"p27_ghost_gets_no_recap": not res.has("recap")})
		d.request_continue.rpc_id(1))
	d.returned_to_lobby.connect(func() -> void:
		await _wait(0.2)
		_ghost_report.rpc_id(1, {"ghost_becomes_player_in_lobby": not d.is_ghost(me) and not p.ghost})
		await _wait(0.3)
		get_tree().quit(), CONNECT_ONE_SHOT)


func _host_phase14_checks(inv: Investigation, d: Director) -> void:
	## Phase 14 (case 001): telemetry counts actions; an idle player gets a lead that points at their own data;
	## leads cap at 3; request slips reach only the target role and credit both players; assists halve waits and
	## stop when the helper or the helped walks away; nothing sent carries the solution or an unearned item.
	var scene := get_tree().current_scene
	var act := scene.get_node("Activity") as Activity
	var leads := scene.get_node("Leads") as Leads
	var assist := scene.get_node("Assist") as Assist
	d._deadline_ms += 15000
	var acted := false
	for peer: int in d.roles:
		acted = acted or not act.actions_of(peer).is_empty()
	_host_checks["telemetry_counts_actions"] = act.is_running() and acted
	# P14-02: make a teammate idle (nothing open, nothing done for a long while): a lead turns up within a tick.
	var c := -1
	for peer: int in d.roles:
		if peer != 1:
			c = peer
	act._p[c]["focus"] = {}
	act._p[c]["last_ms"] = Time.get_ticks_msec() - int(Leads.LEAD_AFTER_S * act.scale() * 1000) - 5000
	leads._quiet_ms.erase(c)
	await _wait(0.4)
	_host_checks["idle_player_gets_a_lead"] = not leads.host_leads(c).is_empty()
	for i: int in 5:
		leads.host_give_lead(c)
	_host_checks["leads_capped_at_3"] = leads.host_leads(c).size() <= Leads.MAX_LEADS
	# P14-03: a slip from one role to another. Find a sender and a target role held by somebody else.
	var to_role := ""
	var from := -1
	for peer: int in d.roles:
		var t: Array = leads.slip_targets(peer)
		if not t.is_empty():
			from = peer
			to_role = t[0]
			break
	_host_checks["slip_refused_for_strangers"] = leads.host_slip(999, to_role, 0, "s0") == "" and leads.host_slip(from, to_role, 7, "s0") == "" and leads.host_slip(from, to_role, 0, "nope") == ""
	var sid := leads.host_slip(from, to_role, 1, "s2")
	await _wait(0.3)
	var holders: Array = d.roles.keys().filter(func(p: int) -> bool: return to_role in d.roles[p])
	var only_target := sid != "" and int(leads.lamps.get(to_role, 0)) == 1
	var target_got := false
	for entry: Dictionary in leads.sent_log:
		if entry["what"] == "slips":
			only_target = only_target and int(entry["peer"]) in holders
			target_got = target_got or (entry["data"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == sid)
	_host_checks["slip_reaches_only_target_role"] = only_target and target_got
	var answerer: int = holders[0]
	var before_from := int(act.actions_of(from).get("request_answered", 0))
	_host_checks["slip_wrong_role_cannot_answer"] = not leads.host_answer(from, sid, "") if not (to_role in d.roles[from]) else true
	var answered := leads.host_answer(answerer, sid, "")
	await _wait(0.2)
	_host_checks["slip_answer_credits_both"] = answered and not leads.host_slips().has(sid) and int(act.actions_of(from).get("request_answered", 0)) == before_from + 1 and int(act.actions_of(answerer).get("request_answered", 0)) >= 1 and int(leads.lamps.get(to_role, 0)) == 0
	# Answer by printing: one sheet of the target role's paper, the footer says who it was for.
	var sid2 := leads.host_slip(from, to_role, 0, "s0")
	var ev: Array = inv.sent_ids.get(answerer, []).filter(func(eid: String) -> bool: return inv._by_id[eid]["role"] == to_role and inv._by_id[eid]["kind"] != "lab")
	var paper_before := int(inv.paper.get(to_role, 0))
	var printed := paper_before > 0 and not ev.is_empty() and leads.host_answer(answerer, sid2, str(ev[0]))
	_host_checks["slip_answer_by_print"] = printed and int(inv.paper[to_role]) == paper_before - 1 and inv._queue.any(func(q: Dictionary) -> bool: return str(q.get("role", "")).contains("for %s" % Net.display_name(from))) or paper_before == 0
	# Privacy: nothing in any lead or slip names the solution, a contradiction pair or an item the player hasn't got.
	var hidden_titles: Array = []
	for e: Dictionary in d._current["evidence"]:
		if e.get("hidden", false) and not (e["id"] in inv.unlocked_ids()):
			hidden_titles.append(str(e["title"]))
	var secret := JSON.stringify(d._current["solution"]["explanation"])
	var private_ok := true
	for entry: Dictionary in leads.sent_log:
		var peer: int = entry["peer"]
		private_ok = private_ok and not d.is_ghost(peer) and not (d.roles.get(peer, []) as Array).is_empty()
		var text := JSON.stringify(entry["data"])
		private_ok = private_ok and not text.contains(secret.substr(1, 40)) and not text.contains("contradiction")
		for t: String in hidden_titles:
			private_ok = private_ok and not text.contains(t)
		for item: Dictionary in entry["data"]:
			if str(item.get("eid", "")) != "":
				private_ok = private_ok and (inv.sent_ids.get(peer, []) as Array).has(item["eid"])
			if str(item.get("dig", "")) != "":
				var jobs := Casework.of(self)._jobs  # P25: the longer jobs are leads too
				private_ok = private_ok and str((jobs[item["dig"]] if jobs.has(item["dig"]) else inv._digs_by_id[item["dig"]])["role"]) in d.roles[peer]
			if not private_ok:
				_log("a lead or slip %d should not have: %s" % [peer, item])
				break
	_host_checks["leads_and_slips_private"] = private_ok and not leads.sent_log.is_empty()
	# P14-04: the host (the Lead) reads out numbers at another role's station. A remote teammate is moved on the
	# host only for the length of the call, like the Archive checks, so the help drops on the next check.
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	var other_role := ""
	var helped := -1
	for peer: int in d.roles:
		if peer != 1 and not (Roles.LEAD in d.roles[peer]):
			helped = peer
			other_role = str(d.roles[peer][0])
	var desk := scene.get_node(str(Roles.DESKS[other_role]) + "/Computer") as Node3D
	var hp := Player.find(get_tree(), helped)
	var was := hp.global_position
	me.global_position = desk.global_position * Vector3(1, 0, 1) + Vector3(0.8, 0.05, 1.0)
	hp.global_position = desk.global_position * Vector3(1, 0, 1) + Vector3(-0.3, 0.05, 0.9)
	var own_task := not assist.host_offer(helped, "station:" + other_role, desk.global_position)
	var offered := assist.host_offer(1, "station:" + other_role, desk.global_position)
	var halved := Assist.factor(inv, "station:" + other_role) == Assist.FACTOR
	hp.global_position = was
	_host_checks["assist_halves_waits"] = own_task and offered and halved and int(act.actions_of(1).get("assist", 0)) >= 1
	await _wait(0.6)
	_host_checks["assist_stops_when_apart"] = not assist.helping.has("station:" + other_role) and Assist.factor(inv, "station:" + other_role) == 1.0
	me.global_position = home
	await _wait(0.2)


func _host_phase15_checks(inv: Investigation, d: Director) -> void:
	## Phase 15 (case 001, 1 star): attribution on everything, theory slots, undo, notebook posts,
	## and nothing the clients got carries the two_views pairing.
	var board := inv.board_node()
	var leads := get_tree().current_scene.get_node("Leads") as Leads
	d._deadline_ms += 10000
	var peers: Array = d.roles.keys()
	peers.sort()
	var a: int = peers[0]
	var b: int = peers[peers.size() - 1]
	var w := _pin_test(inv, a, "E29", "22:35", Vector2(-1.2, 0.3))
	var r := _pin_test(inv, b, "E07", "22:30", Vector2(-0.4, 0.3))
	var s := board.host_string(b, w, r, "contradicts")
	var n := board.host_note(a, w, Vector2.ZERO, "glasses?")
	_host_checks["attribution_on_items_strings_notes"] = w != "" and board.items[w]["nm"] == Net.display_name(a) and int(board.items[w]["c"]) == Net.color_index(a) \
		and board.items[r]["nm"] == Net.display_name(b) and board.strings[s]["nm"] == Net.display_name(b) and board.notes[n]["nm"] == Net.display_name(a)
	# P15-01: a printed sheet's footer names the printer.
	var printer_peer := -1
	var eid := ""
	for peer: int in d.roles:
		for e2: String in inv.sent_ids.get(peer, []):
			if inv._by_id[e2]["kind"] != "lab" and int(inv.paper.get(inv._by_id[e2]["role"], 0)) > 0:
				printer_peer = peer
				eid = e2
	var printed := printer_peer != -1 and inv.host_print(printer_peer, eid, "")
	_host_checks["printed_sheet_names_printer"] = printed and inv._queue.any(func(q: Dictionary) -> bool: return str(q.get("pby", "")) == Net.display_name(printer_peer)) or printer_peer == -1
	var th := board._add_item(1, {"title": "THEORY", "text": "Marty did it", "kind": "theory", "stamp": "", "eid": "", "role": ""}, Vector2(1.2, 0.3))
	# Privacy: no lead, slip or board state carries the pairing, which side is true, or the tell.
	var secrets: Array = []
	for v: Dictionary in d._current.get("two_views", []):
		secrets.append(str(v["note"]).left(30))
	for t: Dictionary in d._current.get("witness_tells", []):
		secrets.append(str(t["note"]).left(30))
		secrets.append(str(inv._by_id[t["tell"]]["title"]))
	var leak := false
	for entry: Dictionary in leads.sent_log:
		var text := JSON.stringify(entry["data"])
		for sec: String in secrets:
			leak = leak or text.contains(sec)
	var bj := JSON.stringify(board._state())
	for sec: String in secrets:
		leak = leak or bj.contains(sec)
	_host_checks["two_views_never_sent"] = not leak and not secrets.is_empty()
	# P15-03: slots. Drag the theory card into WHO; the accusation reminder reads it back.
	var who_at := InvestigationBoard.slot_rect("who").get_center()
	board.host_move(1, th, who_at, true)
	_host_checks["theory_slot_holds_card"] = InvestigationBoard.slot_at(board.items[th]["p"]) == "who" and board.slot_contents("who").has("Theory: Marty did it") and board.slot_contents("why").is_empty()
	# P15-07: undo your own last move; refused once somebody else has moved it since.
	var start: Vector2 = board.items[w]["p"]
	board.host_move(a, w, Vector2(0.5, -0.2), false)
	board.host_move(a, w, Vector2(0.6, -0.2), true)
	var undone := board.host_undo(a) and (board.items[w]["p"] as Vector2).distance_to(start) < 0.001
	board.host_move(a, w, Vector2(0.6, 0.4), true)
	board.host_move(b, w, Vector2(-0.6, 0.4), true)
	var blocked := not board.host_undo(a) and (board.items[w]["p"] as Vector2).distance_to(Vector2(-0.6, 0.4)) < 0.01
	var string_undo := board.host_cut(b, s) and board.host_undo(b) and board._strung(w, r)
	_host_checks["undo_own_last_action"] = undone and blocked and string_undo and not board.host_undo(999)
	# P15-06: a notebook line posts as an attributed sticky.
	var posted := board.host_post_note(a, "check Darla's glasses")
	_host_checks["notebook_post_is_attributed"] = posted != "" and board.items[posted]["nm"] == Net.display_name(a) and str(board.items[posted]["d"]["text"]) == "check Darla's glasses"
	await _wait(0.3)


func _p14_shots(prefix: String, p: Player) -> void:
	## Phase 14 look (solo host, run with --fast): a lit request lamp and the lead cards in the office, the station's
	## leads + slips view, the request slip form, and a ghost's haunt bingo card. The slip is faked locally (solo play
	## has no other station to send one).
	var d := _director()
	var scene := get_tree().current_scene
	var leads := scene.get_node("Leads") as Leads
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	(scene.get_node("Distractions") as Distractions).auto = false  # no fire drill closing the station mid-shot
	d.request_propose("case_01")
	await _await_state(Session.State.INVESTIGATION, 30.0)
	d._deadline_ms += 120000
	await _wait(1.0)
	leads.host_give_lead(1)
	leads.host_give_lead(1)
	leads._c_slips([{"id": "R1", "from": "Cat", "from_role": "Forensics Specialist", "to_role": Roles.FIELD, "kind": 0, "subject": "Marty Bloom"}])
	leads._c_lamps({Roles.FIELD: 1})
	await _wait(0.5)
	var desk := scene.get_node("FieldDesk/Computer") as Node3D
	var at := desk.global_position * Vector3(1, 0, 1) + Vector3(-0.9, 0.05, 1.5)
	var look := desk.global_position + Vector3(0, 0.15, 0) - (at + Vector3(0, 1.45, 0))
	p.global_position = at
	p.set("_yaw", atan2(-look.x, -look.z))
	p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))
	await _wait(0.8)
	await _snap("%s_p14_lamp.png" % prefix)
	var ui := scene.get_node("StationUI")
	ui.call("open", Roles.FIELD)
	var e: Dictionary = (scene.get_node("Investigation") as Investigation).evidence.filter(func(x: Dictionary) -> bool: return x["role"] == Roles.FIELD)[0]
	ui.set("_last_item", e)
	ui.call("_show_tool", "inbox")
	await _wait(0.4)
	await _snap("%s_p14_inbox_ui.png" % prefix)
	var real_roles := d.roles
	d.roles = {1: [Roles.LEAD, Roles.FIELD], 2: [Roles.FORENSIC], 3: [Roles.INTEL]}  # pretend teammates, this client only
	ui.set("_compose", {"to": Roles.INTEL, "kind": 2, "subject": "s2"})
	ui.call("_show_tool", "compose")
	await _wait(0.4)
	await _snap("%s_p14_slip_ui.png" % prefix)
	d.roles = real_roles
	ui.call("close")
	var dist := scene.get_node("Distractions") as Distractions
	leads._c_leads([])
	leads._c_slips([])
	dist._c_bingo([{"text": "Rattle the forensics bench", "done": true}, {"text": "Possess something near the Investigation Board", "done": false}, {"text": "Flicker a lamp", "done": true}])
	await _wait(0.5)
	await _snap("%s_p14_bingo.png" % prefix)


func _p15_shots(prefix: String, p: Player) -> void:
	## Phase 15 look (solo host, run with --fast): a worked board (attribution tags in four colours, the
	## WHO / HOW / WHY slots), the board from 3 m away,
	## the station's "find on board" row, the accusation reminder and the pocket notebook. Teammates are faked by
	## rewriting names and colours locally after each host call.
	var d := _director()
	var scene := get_tree().current_scene
	var inv := scene.get_node("Investigation") as Investigation
	var board := inv.board_node()
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	(scene.get_node("Distractions") as Distractions).auto = false
	d.request_propose("case_01")
	await _await_state(Session.State.INVESTIGATION, 30.0)
	d._deadline_ms += 900000
	await _wait(1.0)
	for s: Node in get_tree().get_nodes_in_group("sheets"):
		s.queue_free()  # the freebies would hide the board's lower edge
	var fake := func(id: String, nm: String, c: int) -> void:
		if board.items.has(id):
			board.items[id]["nm"] = nm
			board.items[id]["c"] = c
			(board._visuals[id] as Node).free()
			board._visuals.erase(id)
			board._c_item(id, board.items[id])
		elif board.strings.has(id):
			board.strings[id]["nm"] = nm
			board.strings[id]["c"] = c
			board._c_string(id, board.strings[id])
		elif board.notes.has(id):
			board.notes[id]["nm"] = nm
			board.notes[id]["c"] = c
			board._c_note(id, board.notes[id])
	var pin := func(eid: String, at: Vector2) -> String:
		var e: Dictionary = inv._by_id[eid]
		var data := inv._sheet_data(e, false)
		data["pby"] = ["Josh", "Bob", "Cat", "Dan"][randi() % 4]
		inv.spawn_sheet(data, Vector3(0, 1.0, 2.0), Vector3.ZERO)
		var sh := Sheet.find_last(get_tree())
		sh.holder_id = 1
		return board.host_pin(1, str(sh.name), at)
	var w := pin.call("E29", Vector2(-1.25, 0.35)) as String
	var r := pin.call("E07", Vector2(-0.45, 0.35)) as String
	var m3 := pin.call("E03", Vector2(0.35, 0.35)) as String
	var m4 := pin.call("E04", Vector2(1.15, 0.35)) as String
	var e12 := pin.call("E12", Vector2(1.15, -0.82)) as String
	var e06 := pin.call("E06", Vector2(-0.0, -0.82)) as String
	var th := board._add_item(1, {"title": "THEORY", "text": "Marty came back at 23:10 with the pie tent dolly", "kind": "theory", "stamp": "", "eid": "", "role": "", "pby": "Josh"}, Vector2(-1.15, -0.82))
	await _wait(0.6)
	var s1 := board.host_string(1, w, r, "contradicts")
	var s2 := board.host_string(1, m3, m4, "contradicts")
	var s3 := board.host_string(1, m4, e12, "supports")
	var s4 := board.host_string(1, w, m3, "linked")
	var s5 := board.host_string(1, e06, th, "supports")
	var n1 := board.host_note(1, m4, Vector2.ZERO, "23:10 = Marty's pass!")
	board.host_post_note(1, "who owns a blue tarp?")
	await _wait(0.3)
	fake.call(w, "Dan", 3)
	fake.call(r, "Cat", 2)
	fake.call(m3, "Josh", 0)
	fake.call(m4, "Cat", 2)
	fake.call(e12, "Dan", 3)
	fake.call(e06, "Bob", 1)
	fake.call(th, "Josh", 0)
	fake.call(s1, "Bob", 1)
	fake.call(s2, "Josh", 0)
	fake.call(s3, "Cat", 2)
	fake.call(s4, "Dan", 3)
	fake.call(s5, "Bob", 1)
	fake.call(n1, "Bob", 1)
	await _wait(1.5)
	var ui := scene.get_node("BoardUI")
	ui.call("open", board)
	ui.set("_pan", Vector2(0.0, -0.2))
	ui.set("_dist", 2.1)
	ui.call("_update_camera")
	await _wait(0.8)
	await _snap("%s_p15_board.png" % prefix)
	ui.call("close")
	# From 3 m: stand back from the board and look at the evidence zone.
	var target := board.to_world(Vector2(-0.4, 0.0))
	var at := target + board.global_transform.basis.z.normalized() * 3.0
	at.y = p.global_position.y
	p.global_position = at
	var look := target - (at + Vector3(0, 1.45, 0))
	p.set("_yaw", atan2(-look.x, -look.z))
	p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))
	await _wait(0.8)
	await _snap("%s_p15_marks_3m.png" % prefix)
	var st := scene.get_node("StationUI")
	st.call("open", Roles.INTEL)
	st.call("_show_tool", "comms_logs")
	st.set("_item", inv.evidence.filter(func(x: Dictionary) -> bool: return x["id"] == "E07")[0])
	st.call("_refresh_viewer")
	await _wait(0.5)
	await _snap("%s_p15_find_on_board.png" % prefix)
	st.call("close")
	await _wait(0.3)
	var nb := scene.get_node("NotebookUI") as NotebookUI
	nb.lines = ["Darla: glasses on her head?", "Pass V-07 in 23:10, out 23:55", "Who rents an industrial pie oven??"]
	nb.open()
	await _wait(0.4)
	await _snap("%s_p15_notebook.png" % prefix)
	nb.close()


func _p16_shots(prefix: String, p: Player) -> void:
	## Phase 16 look (solo host, run with --fast): the resume card, the Esc menu with the host's panel (someone
	## dropped, then the hand-over), and the HUD while the clock waits. Teammates are faked in the roster.
	var d := _director()
	var scene := get_tree().current_scene
	var hud := scene.get_node("HUD")
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	(scene.get_node("Distractions") as Distractions).auto = false
	d.resume_offered.emit({"number": "004", "title": "The Fair Heist", "left": 680.0, "team": ["Bob", "Cat"]})
	await _wait(0.6)
	await _snap(prefix + "_resume.png")
	scene.get_node("LobbyUI").call("_close_resume")
	d.request_propose("case_01")
	await _await_state(Session.State.INVESTIGATION, 30.0)
	d._deadline_ms += 900000
	d._c_clock.rpc(680.0, false, 0.0, 1.0)
	d._deadline_ms = Time.get_ticks_msec() + 680000
	d.roles = {1: ["lead"], 900001: ["intel"], 900003: ["forensic", "field"]}
	Net.away[900001] = {"name": "Bob", "color": 1, "cosmetics": {}, "pid": "x", "until_ms": Time.get_ticks_msec() + 161000, "gone": false}
	Net.players[900003] = {"name": "Dan", "color": 3, "cosmetics": Closet.clean({})}
	Net.roster_changed.emit()
	await _wait(4.0)
	d.host_toggle_pause()
	await _wait(1.0)
	await _snap(prefix + "_paused.png")
	hud.call("_set_paused", true)
	await _wait(0.5)
	await _snap(prefix + "_host.png")
	Net.away[900001]["until_ms"] = 0
	await _wait(0.5)
	await _snap(prefix + "_handover.png")
	Net.players.erase(900003)
	Net.lost_connection = true
	Net.mode = Net.Mode.JOIN
	Net.leave("Lost the connection to the host. If they're still there, rejoin to get your desk back.")
	await _wait(1.0)
	await _snap(prefix + "_menu.png")


func _p17_shots(prefix: String, p: Player) -> void:
	## Phase 17 look (solo host): the settings tabs, the Esc menu's player list, and the no-microphone kit (speech
	## bubble, talking and "can't hear you" signs, chat log, quick-call wheel). Teammates are faked in the roster.
	var scene := get_tree().current_scene
	var hud := scene.get_node("HUD")
	var comms := scene.get_node("Comms") as Comms
	var ui := scene.get_node("CommsUI") as CommsUI
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	for f: Array in [[900003, "Dan", 3], [900004, "Cat", 2]]:
		Net.players[f[0]] = {"name": f[1], "color": f[2], "cosmetics": Closet.clean({"hat": f[2] % 3}), "tag": str(f[1])}
		(scene.get_node("PlayerSpawner") as MultiplayerSpawner).spawn(f[0])
	Net.roster_changed.emit()
	await _wait(0.5)
	p.set("_yaw", 0.0)
	p.set("_pitch", 0.0)
	p.global_position = Vector3(0, 0.05, 5.2)
	for f: Array in [[900003, -0.9], [900004, 0.9]]:
		var q := Player.find(get_tree(), f[0])
		q.set_physics_process(false)
		q.global_position = Vector3(f[1], 0.05, 2.6)
		q.rotation.y = PI
	(scene.get_node("Voice") as VoiceChat)._last_heard[900004] = Time.get_ticks_msec() + 60000
	comms._flag_until = {[900004, 900003]: Time.get_ticks_msec() + 60000}
	hud.call("_refresh_roster")
	comms.host_say(1, "Did anyone check the pie tent?")
	comms.host_say(900003, "Found something!")
	comms.host_say(900004, "Marty's pass was used at 23:10")
	await _wait(0.6)
	await _snap(prefix + "_talk.png")
	# Through the real keys: hold C, flick up, let go. Then type a line with Enter.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	P17Test.key(KEY_C)
	await _wait(0.1)
	var flick := InputEventMouseMotion.new()
	flick.relative = Vector2(5, -90)
	Input.parse_input_event(flick)
	await _wait(0.2)
	await _snap(prefix + "_wheel.png")
	P17Test.key(KEY_C, false)
	await _wait(0.2)
	_log("wheel sent: %s, look unlocked: %s" % [str(ui._log.back()["text"]) == Comms.QUICK[1], not p.look_locked])
	P17Test.key(KEY_ENTER)
	await _wait(0.2)
	(ui._edit).text = "typed line"
	P17Test.key(KEY_ENTER)
	await _wait(0.2)
	_log("chat sent: %s, controls back: %s" % [str(ui._log.back()["text"]) == "typed line", p.input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED])
	hud.call("_set_paused", true)
	await _wait(0.4)
	await _snap(prefix + "_people.png")
	hud.call("_open_settings")
	for i: int in 4:
		(hud.get("_settings") as SettingsPanel).show_tab(i)
		await _wait(0.4)
		await _snap(prefix + "_tab%d.png" % i)
	hud.call("_set_paused", false)
	for q: int in 3:
		Settings.put("quality", q)
		await _wait(0.6)
		await _snap(prefix + "_quality%d.png" % q)
	Net.players.erase(900003)
	Net.players.erase(900004)
	Net.leave()
	await _wait(0.8)
	await _snap(prefix + "_menu.png")
