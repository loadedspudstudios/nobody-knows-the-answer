class_name P19Test
extends Node
## Phase 19 checks inside the normal autotest: the Director's pacing on paper (2, 3 and 4 players, every mood), each new
## interruption, status updates and forms, and the office characters, including who gets sent what (P19-07).
## Also the --p19_shots screenshots.

const TOTAL: float = 900.0
const SEEDS: int = 12

var _seen: Dictionary = {}


func _office() -> Node3D:
	return get_tree().current_scene as Node3D


func _dist() -> Distractions:
	return _office().get_node("Distractions") as Distractions


func _trouble() -> Interruptions:
	return _office().get_node("Interruptions") as Interruptions


func _calls() -> SupervisorCalls:
	return _office().get_node("SupervisorCalls") as SupervisorCalls


func _staff() -> OfficeStaff:
	return _office().get_node("OfficeStaff") as OfficeStaff


func _chase() -> CatChase:
	return _office().get_node("CatChase") as CatChase


func _d() -> Director:
	return _office().get_node("Director") as Director


func _inv() -> Investigation:
	return _office().get_node("Investigation") as Investigation


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Waits until every client sees the office the way the host does (or gives up).
func _in_step() -> bool:
	var end := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end:
		_seen = {}
		_ask.rpc()
		var stop := Time.get_ticks_msec() + 1500
		while _seen.size() < _clients().size() and Time.get_ticks_msec() < stop:
			await get_tree().process_frame
		if _seen.size() == _clients().size() and _seen.values().all(func(v: Array) -> bool: return v == _view()):
			return true
		await _wait(0.1)
	print("[p19] host ", _view(), " clients ", _seen)
	return false


func _clients() -> Array:
	return Net.players.keys().filter(func(p: int) -> bool: return p != 1)


func _view() -> Array:
	var t := _trouble()
	return [t.crashed, t.power_out(), t.parcel_role, t.puddles.keys(), _calls().call_kind, _calls().call_target, _calls().form_target, _staff().visitor_role, _dist().mood, _chase().active]


@rpc("authority", "reliable")
func _ask() -> void:
	_answer.rpc_id(1, _view())


@rpc("any_peer", "reliable")
func _answer(v: Array) -> void:
	if multiplayer.is_server():
		_seen[multiplayer.get_remote_sender_id()] = v


## Nothing left open from an earlier check.
func clear() -> void:
	var dist := _dist()
	if dist.phone_ringing:
		dist._stop_ring(0, "")
	while dist.jammed:
		dist.host_fix_press(1)
	for role: String in _trouble().crashed.keys():
		_trouble().host_fix(role, 0)
	for id: int in _trouble().puddles.keys():
		_trouble().host_mop(id, 0, 1.0)
	if _trouble().parcel_role != "":
		_trouble().parcel().global_position = Interruptions.PARCEL_HOME
		_trouble()._tick_parcel()
	var calls := _calls()
	if calls.call_kind != "":
		dist.host_closed(calls.call_kind)
		calls._c_call.rpc("", 0, 0.0)
	if calls.form_target != 0:
		calls._end_form("form_expired")


# --- P19-01 / P19-02 on paper --------------------------------------------------------------------------

func pacing_checks() -> Dictionary:
	var out := {}
	var quiet := true
	var caps := true
	var gaps := true
	var teams := true
	var ends := true
	var backs_off := true
	var shape := {}
	for n: int in [2, 3, 4]:
		for mood: String in Pacing.MOODS:
			var late := {0.3: 0, 1.4: 0}  # individual distractions after half time, for a struggling and a cruising team
			for pace: float in [0.3, 1.0, 1.4]:
				for seed: int in SEEDS:
					var ev := Pacing.simulate(TOTAL, n, mood, pace, seed)
					var last := {}
					var count := {}
					for i: int in ev.size():
						var e: Dictionary = ev[i]
						var t: float = e["t"]
						var who: int = e["target"]
						quiet = quiet and t >= Pacing.QUIET_S
						ends = ends and t <= TOTAL - Pacing.LAST_S
						for j: int in i:
							var o: Dictionary = ev[j]
							if float(o["until"]) > t and int(o["target"]) == who:
								if who == 0:
									teams = false
								else:
									caps = false
						if who != 0:
							gaps = gaps and t - float(last.get(who, -999.0)) >= Pacing.COOLDOWN_S
							last[who] = t
							count[who] = int(count.get(who, 0)) + 1
							caps = caps and int(count[who]) <= Pacing.MAX_PER_PLAYER
							if late.has(pace) and t >= TOTAL / 2:
								late[pace] += 1
						if pace == 1.0 and n == 4:
							var s: Dictionary = shape.get_or_add(mood, {"solo": 0, "team": 0})
							s["team" if who == 0 else "solo"] += 1
							s[e["kind"]] = int(s.get(e["kind"], 0)) + 1
			backs_off = backs_off and late[0.3] * 1.5 <= late[1.4] and late[1.4] >= SEEDS
			print("[p19] %d players, %s: after half time %.1f when struggling, %.1f when cruising" % [n, mood, late[0.3] / float(SEEDS), late[1.4] / float(SEEDS)])
	out["pacing_quiet_start"] = quiet
	out["pacing_quiet_ending"] = ends
	out["pacing_one_open_per_player"] = caps
	out["pacing_60s_between_hits"] = gaps
	out["pacing_one_team_event_at_a_time"] = teams
	out["pacing_struggling_team_left_alone"] = backs_off
	print("[p19] a steady team of four, %d cases per mood: %s" % [SEEDS, shape])
	var top := func(mood: String) -> String:
		var best := ""
		for k: String in shape[mood]:
			if not (k in ["solo", "team"]) and (best == "" or int(shape[mood][k]) > int(shape[mood][best])):
				best = k
		return best
	out["mood_micromanager_wants_updates"] = int(shape["micromanager"].get("status", 0)) >= 2 * int(shape["bureaucrat"].get("status", 0)) and int(shape["micromanager"].get("status", 0)) >= SEEDS
	out["mood_bureaucrat_loves_forms"] = top.call("bureaucrat") == "form"
	out["mood_chaos_more_team_events"] = int(shape["chaos"]["team"]) >= 2 * int(shape["micromanager"]["team"])
	out["mood_slacker_fewer_and_pointless"] = int(shape["slacker"]["solo"]) * 1.3 <= int(shape["micromanager"]["solo"]) and top.call("slacker") == "pointless"
	# Idle players first, and never somebody who still has one open.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ctx := {"total": TOTAL, "peers": [1, 2, 3, 4], "leads": [1], "open": {"jam": 2}, "team_open": false, "idle": {1: 0.0, 2: 90.0, 3: 50.0, 4: 2.0}, "progress": 0.5, "mood": "chaos"}
	var idle_first := true
	for i: int in 40:
		var pick := Pacing.choose(300.0, {}, ctx, rng)
		idle_first = idle_first and int(pick["target"]) == (1 if pick["kind"] in Pacing.LEAD_KINDS else 3)
	out["pacing_prefers_idle_players"] = idle_first
	var bag := {}
	_dist()._mood_bag = []
	var was := _dist().mood
	for i: int in 4:
		bag[_dist().host_pick_mood({})] = true
	out["four_cases_four_moods"] = bag.size() == 4 and _dist().host_pick_mood({"mood": "slacker"}) == "slacker"
	_dist().mood = was
	return out


# --- live, during a case -----------------------------------------------------------------------------------

func host_run(target: int) -> Dictionary:
	var d := _d()
	d._deadline_ms += 100000
	var out := pacing_checks()
	clear()
	out["briefing_names_the_mood"] = CaseLibrary.briefing(d._current).get("mood", {}).get("id", "") == _dist().mood and Pacing.MOODS.has(_dist().mood)
	out.merge(await _crash_checks(target))
	out.merge(await _power_checks())
	out.merge(await _parcel_checks(target))
	out.merge(await _puddle_checks(target))
	out.merge(await _tray_checks())
	out.merge(await _status_checks())
	out.merge(await _form_checks(target))
	out.merge(await _staff_checks())
	out.merge(await _chase_checks())
	for k: String in out:
		if not out[k]:
			print("[p19] FAILED ", k)
	return out


func _crash_checks(target: int) -> Dictionary:
	var out := {}
	var t := _trouble()
	var inv := _inv()
	t.host_crash(target)
	out["crash_hits_one_of_their_stations"] = t.crashed.size() == 1 and t.crashed.keys()[0] in _d().roles[target] and _dist().open.get("crash", 0) == target
	var role: String = t.crashed.keys()[0]
	out["crash_seen_by_everyone"] = await _in_step()
	out["crash_stops_the_station"] = not inv._station_ok(role)
	# The host's own player walks over and holds the key; letting go starts again.
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	var pc := t._computer(role)
	me.global_position = pc.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.5)
	await _wait(0.1)
	t.hold_override = false
	me.request_interact.rpc_id(1, pc.get_path())
	await _wait(Interruptions.REBOOT_S * _d().lab_scale() + 0.15)
	out["reboot_needs_holding"] = t.crashed.has(role)
	t.hold_override = true
	me.request_interact.rpc_id(1, pc.get_path())
	await _wait(Interruptions.REBOOT_S * _d().lab_scale() + 0.15)
	out["holding_reboots_it"] = not t.crashed.has(role) and inv._station_ok(role) and not _dist().open.has("crash")
	t.hold_override = false
	# P19-04: fetching IT works too, and coffee makes Desmond fly.
	t.host_crash(target)
	var it: OfficeNpc = _staff().npcs["it"]
	me.global_position = it.global_position * Vector3(1, 0, 1) + Vector3(-1.2, 0.05, 0)
	await _wait(0.1)
	me.request_interact.rpc_id(1, it.get_path())
	out["it_is_busy_when_fetched_twice"] = _staff().host_talk("it", me) == "busy"
	var left := 12.0
	while not t.crashed.is_empty() and left > 0.0:
		await _wait(0.1)
		left -= 0.1
	out["it_fixes_the_computer"] = t.crashed.is_empty()
	out["crash_over_for_everyone"] = await _in_step()
	me.global_position = home
	return out


func _power_checks() -> Dictionary:
	var out := {}
	var t := _trouble()
	var lamp := _office().get_node("Lamp0") as OmniLight3D
	var mask := lamp.light_cull_mask
	var me := Player.find(get_tree(), 1)
	t.host_power_cut()
	await _wait(0.05)
	out["power_cut_goes_dark"] = t.power_out() and lamp.light_cull_mask == 0 and me.get("_torch") != null
	out["power_cut_locks_stations"] = _dist().stations_locked() and not _inv()._open()
	var ctx := _dist()._context()
	out["power_cut_counts_as_a_team_event"] = ctx["team_open"]
	_dist().host_fire_drill()
	out["no_drill_in_the_dark"] = _dist().drill_until_ms == 0
	await _wait(Interruptions.POWER_S * _d().lab_scale() + 0.2)
	out["lights_come_back"] = not t.power_out() and lamp.light_cull_mask == mask and me.get("_torch") == null and not _dist().stations_locked()
	out["power_same_for_everyone"] = await _in_step()
	return out


func _parcel_checks(target: int) -> Dictionary:
	var out := {}
	var t := _trouble()
	t.host_deliver(target)
	await _wait(0.6)
	var role := t.parcel_role
	out["parcel_lands_on_their_desk"] = role in _d().roles[target] and t.parcel().global_position.distance_to(t.desk_of(role).to_global(Interruptions.PARCEL_SPOT)) < 0.35
	out["parcel_blocks_the_desk"] = t.desk_prompt(role, target).contains("parcel") and t.host_desk_blocked(role, Player.find(get_tree(), target))
	out["parcel_seen_by_everyone"] = await _in_step()
	t.parcel().host_place(t.desk_of(role).to_global(Vector3(0, 0, 1.6)) * Vector3(1, 0, 1), Vector3.UP, 0.0)
	await _wait(0.3)
	out["moving_the_parcel_frees_it"] = t.parcel_role == "" and not _dist().open.has("delivery")
	# It has to sit still on every desk, whatever else is lying there.
	var steady := true
	for p: int in _d().roles:
		for r: String in _d().roles[p]:
			t.host_deliver(p, r)
			await _wait(0.7)
			if t.parcel_role != r:
				steady = false
				print("[p19] the parcel slid off the %s: %s, role now '%s'" % [Roles.DESKS[r], t.parcel().global_position, t.parcel_role])
			t.parcel().global_position = Interruptions.PARCEL_HOME
			await _wait(0.1)
	out["parcel_stays_put_on_every_desk"] = steady
	return out


func _puddle_checks(target: int) -> Dictionary:
	var out := {}
	var t := _trouble()
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	t.host_spill(target)
	await _wait(0.1)
	out["spill_makes_one_puddle"] = t.puddles.size() == 1 and _dist().open.get("coffee", 0) == target
	out["puddle_seen_by_everyone"] = await _in_step()
	var id: int = t.puddles.keys()[0]
	var p: Puddle = t.puddles[id]
	# Walk through it with something in hand: you slide, and you drop it.
	var mug := _office().get_node("Props/Mug3") as Prop
	me.global_position = p.global_position + Vector3(0, 0.05, 0.95)
	mug.host_release(Vector3.DOWN, 0.1)
	mug.host_interact(me)
	me.set("_yaw", 0.0)
	me.forced_input = Vector2(0, -1)
	var slipped := false
	for i: int in 60:
		await get_tree().physics_frame
		slipped = slipped or me.is_slipping()
	me.forced_input = Vector2.ZERO
	out["puddle_makes_you_slip"] = slipped
	out["slipping_drops_what_you_hold"] = mug.holder_id != 1
	for i: int in Interruptions.MOP_PRESSES:
		t.host_mop(id, 1)
	out["five_presses_mop_it_up"] = t.puddles.is_empty() and not _dist().open.has("coffee")
	# Left alone, the Janitor sees to it.
	t.host_spill(target)
	await _wait(0.1)
	_staff().host_mop_up(t.puddles.keys()[0])
	var left := 12.0
	while not t.puddles.is_empty() and left > 0.0:
		await _wait(0.1)
		left -= 0.1
	out["janitor_mops_up"] = t.puddles.is_empty() and await _in_step()
	me.global_position = home
	return out


func _tray_checks() -> Dictionary:
	var out := {}
	var inv := _inv()
	var t := _trouble()
	for i: int in 3:
		inv._enqueue({"title": "TRAY TEST %d" % i, "text": "", "kind": "theory", "stamp": "", "eid": "", "role": ""})
	var wait := 10.0  # the printer may still have something else to do
	while t.tray_sheets().size() < 2 and wait > 0.0:
		await _wait(0.2)
		wait -= 0.2
	await _wait(0.8)
	out["printer_fills_the_out_tray"] = t.tray_sheets().size() >= 2
	var before := t.tray_sheets()
	t._bump_ready_ms = 0
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	me.global_position = Interruptions.TRAY * Vector3(1, 0, 1) + Vector3(0, 0.05, 0.9)
	me.set_physics_process(false)
	me.anim_speed = 2.0
	await _wait(0.15)
	out["walking_past_is_fine"] = t._bump_ready_ms == 0
	me.anim_speed = Player.RUN_SPEED
	await _wait(0.15)
	me.set_physics_process(true)
	await _wait(1.5)
	var gone := before.filter(func(s: Node) -> bool: return not (s in t.tray_sheets()))
	out["running_into_it_scatters_paper"] = t._bump_ready_ms != 0 and gone.size() >= 1 and before.all(func(s: Node) -> bool: return is_instance_valid(s) and (s as Node3D).global_position.y > -0.02)
	me.global_position = home
	return out


## P19-09: the cat and the mouse, one whole chase and one cut short.
func _chase_checks() -> Dictionary:
	var out := {}
	clear()
	var c := _chase()
	var inv := _inv()
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	out["cat_sleeps_until_needed"] = not c.active and c.cat.pose_name() == "nap" and not c.mouse.visible and c.prompt(1).contains("Pet")
	var mine: Array = []
	for i: int in 3:
		inv.spawn_sheet({"title": "CAT TEST %d" % i, "text": "", "kind": "theory", "stamp": "", "eid": "", "role": ""}, Vector3(-0.5 + i * 0.5, 1.0, 0.42), Vector3.ZERO)
		mine.append(Sheet.find_last(get_tree()))
	await _wait(0.8)
	var before := mine.map(func(s: Sheet) -> Vector3: return s.global_position)
	out["chase_starts"] = c.host_start() and c.active and not c.host_start()
	out["chase_is_a_team_event"] = _dist()._context()["team_open"]
	out["chase_crosses_the_island_and_two_desks"] = c.last_route.size() == CatChase.DESKS_PER_RUN and "CentralIsland" in c.last_route
	# The way: on the floor never through furniture, and up on each of the three.
	var clear_floor := true
	var tops := 0
	var way: PackedVector3Array = c._mouse_way["p"]
	for i: int in range(3, way.size() - 2):
		if way[i].y < 0.1:
			clear_floor = clear_floor and _staff().is_free(way[i])
		elif way[i - 1].y < 0.1:
			tops += 1
	# Every desk, not only the ones this route happened to pick: nothing stands where they jump up or down.
	for n: String in CatChase.SURFACES:
		var over: Array = c._across(n, Vector3.ZERO)
		clear_floor = clear_floor and _staff().is_free(over[0]) and _staff().is_free(over.back())
	out["chase_runs_around_furniture"] = clear_floor and tops == CatChase.DESKS_PER_RUN
	out["chase_seen_by_everyone"] = await _in_step()
	var left := 45.0
	while c.active and left > 0.0:
		await _wait(0.1)
		left -= 0.1
	print("[p19] the chase took %.1f s over %s and moved %d sheets" % [45.0 - left, c.last_route, c.last_pushed])
	out["mouse_gets_home"] = not c.active and not c.mouse.visible
	await _wait(0.6)
	var moved := 0
	var safe := true
	for i: int in mine.size():
		var s := mine[i] as Sheet
		moved += 1 if s.global_position.distance_to(before[i]) > 0.05 else 0
		safe = safe and s.global_position.y > -0.05 and absf(s.global_position.x) < Prop.bounds.x + 0.3 and absf(s.global_position.z) < Prop.bounds.y + 0.3
	out["cat_moves_papers"] = moved >= 2 and c.last_pushed >= moved
	out["no_paper_is_lost"] = safe
	# Again, and this time somebody is quick.
	c._reset()
	c.host_start()
	left = 12.0
	while c._cat_i < 3 and left > 0.0:
		await _wait(0.05)
		left -= 0.05
	me.global_position = Vector3(c.cat.global_position.x + 0.7, 0.05, c.cat.global_position.z + 0.7)
	out["running_cat_can_be_grabbed"] = c.prompt(1).contains("Grab")
	me.request_interact.rpc_id(1, c.cat.get_path())
	await _wait(0.1)
	out["grabbing_the_cat_ends_it"] = not c.active and not _dist()._context()["team_open"]
	out["chase_over_for_everyone"] = await _in_step()
	me.global_position = home
	for s: Sheet in mine:
		s.queue_free()
	return out


func _lead() -> int:
	for p: int in _d().roles:
		if Roles.LEAD in _d().roles[p]:
			return p
	return 1


## The Lead's reply of one kind ("likes", "hates" or "" for the one in between).
func _reply(feeling: String) -> int:
	var mood: Dictionary = Pacing.MOODS[_dist().mood]
	for i: int in 3:
		var kind: String = _calls()._offer[i]
		if (feeling != "" and kind == mood[feeling]) or (feeling == "" and kind != mood["likes"] and kind != mood["hates"]):
			return i
	return -1


func _status_checks() -> Dictionary:
	var out := {}
	var c := _calls()
	var dist := _dist()
	var lead := _lead()
	var other: int = _d().roles.keys().filter(func(p: int) -> bool: return p != lead).front()
	c.sent_log = []
	c.host_call("status", lead)
	out["status_offers_three_replies"] = c._offer.size() == 3 and _reply("likes") >= 0 and _reply("hates") >= 0 and _reply("") >= 0
	out["status_call_seen_by_everyone"] = await _in_step()
	out["status_only_the_lead_answers"] = c.host_use("Intercom", other) and c.sent_log.is_empty() and c.host_answer(other, 0) == "" and c.may_answer(lead) and not c.may_answer(other)
	c.host_use("Intercom", lead)
	out["status_question_goes_to_the_lead"] = c.sent_log == [[lead, "question"]]
	dist._st["hush"] = 0.0
	out["status_good_reply"] = c.host_answer(lead, _reply("likes")) == "good" and not dist.open.has("status")
	await _wait(0.3)
	out["status_good_buys_quiet"] = float(dist._st["hush"]) >= dist._elapsed() + SupervisorCalls.HUSH_S * 0.5 and c.form_target == 0
	c.host_call("status", lead)
	out["status_meh_reply"] = c.host_answer(lead, _reply("")) == "meh"
	await _wait(0.3)
	out["status_meh_costs_nothing"] = c.form_target == 0
	c.host_call("status", lead)
	out["status_bad_reply"] = c.host_answer(lead, _reply("hates")) == "bad"
	await _wait(0.3)
	out["status_bad_means_paperwork"] = c.form_target == lead
	clear()
	c.host_call("status", lead)
	c.call_until_ms = 0
	await _wait(0.15)
	out["status_ignored_means_paperwork"] = c.last_verdict == "ignored" and c.form_target == lead
	clear()
	c.host_call("pointless", other)
	out["pointless_any_reply_will_do"] = c.host_answer(other, 1) == "pointless"
	await _wait(0.2)
	clear()
	return out


func _form_checks(target: int) -> Dictionary:
	var out := {}
	var c := _calls()
	c.host_form(target)
	out["form_seen_by_everyone"] = c.form_target == target and await _in_step()
	out["form_holds_up_printing"] = c.printing_held(target) and not c.printing_held(target + 1)
	var eid := ""
	for e: Dictionary in _d()._current["evidence"]:
		if e["role"] in _d().roles[target] and not e.get("hidden", false) and e["kind"] != "lab":
			eid = e["id"]
			break
	var role: String = _inv()._by_id[eid]["role"]
	var had := int(_inv().paper[role])
	_inv().paper[role] = maxi(1, had)
	out["form_refuses_the_print"] = not _inv().host_print(target, eid, "") and int(_inv().paper[role]) == maxi(1, had)
	_inv().paper[role] = had
	var right: Array = (c._form["answer"] as Array).duplicate()
	var line := c._form_line()
	out["form_line_gives_the_answers"] = range(3).all(func(i: int) -> bool: return line.contains(Barks.FORM_ROWS[i]["options"][right[i]]))
	var wrong := right.duplicate()
	wrong[1] = (int(wrong[1]) + 1) % 3
	out["form_wrong_box_rejected"] = not c.host_file(target, wrong) and not c.host_file(target, [0, 1]) and c.form_target == target
	out["form_right_boxes_accepted"] = c.host_file(target, right) and not c.printing_held(target) and not _dist().open.has("form")
	return out


## P19-04 / P19-07: hand-offs reach the right role and nobody else.
func _staff_checks() -> Dictionary:
	var out := {}
	var s := _staff()
	var inv := _inv()
	var d := _d()
	var v: Dictionary = d._current["visitor"]
	var eid: String = v["unlocks"]
	var early := false
	for peer: int in inv.sent_ids:
		early = early or eid in inv.sent_ids[peer]
	out["envelope_not_sent_early"] = not early and not eid in inv.unlocked_ids()
	out["visitor_comes_once"] = s.host_visitor() and not s.host_visitor()
	out["visitor_seen_by_everyone"] = s.visitor_role == v["role"] and await _in_step()
	var holders: Array = d.roles.keys().filter(func(p: int) -> bool: return v["role"] in d.roles[p])
	s.sent_log = []
	for p: int in d.roles:
		if not p in holders:
			out["envelope_refused_to_other_roles"] = s.host_talk("receptionist", Player.find(get_tree(), p)) == "wrong" and not eid in inv.unlocked_ids()
	out["envelope_handed_to_its_role"] = s.host_talk("receptionist", Player.find(get_tree(), holders[0])) == "envelope" and eid in inv.unlocked_ids()
	var only := true
	for peer: int in inv.sent_ids:
		only = only and (eid in inv.sent_ids[peer]) == (peer in holders)
	out["envelope_sent_only_to_its_role"] = only
	# The Janitor only talks about a minigame the listener already has.
	var ok := true
	for p: int in d.roles:
		var mine := inv.untried_digs(p)
		s.sent_log = []
		var said := s.host_dig_remark(p)
		ok = ok and said != mine.is_empty() and mine.all(func(g: Dictionary) -> bool: return inv._digs_by_id[g["id"]]["role"] in d.roles[p])
		for e: Array in s.sent_log:
			ok = ok and e[0] == p and e[1] == "dig" and mine.any(func(g: Dictionary) -> bool: return str(e[2]).contains(g["title"]))
	out["janitor_only_mentions_your_own_digs"] = ok
	# None of the written lines names anything from the case.
	var words: Array = []
	for list: String in ["suspects", "methods", "motives"]:
		for x: Dictionary in d._current[list]:
			words.append(str(x.get("name", x.get("label", ""))))
	var clean := true
	for who: String in Barks.LINES:
		for set_name: String in Barks.LINES[who]:
			for l: String in Barks.LINES[who][set_name]:
				clean = clean and words.all(func(w: String) -> bool: return w == "" or not l.contains(w))
	out["barks_have_no_case_words"] = clean
	# Dolores takes a call, and that is the end of it: no tip-off for anyone.
	_dist().host_ring(holders[0])
	out["receptionist_takes_the_call"] = s.host_talk("receptionist", Player.find(get_tree(), holders[0])) == "call" and not _dist().phone_ringing
	# The Janitor brings a dropped sheet back to the island.
	inv.spawn_sheet({"title": "DROPPED", "text": "", "kind": "theory", "stamp": "", "eid": "", "role": ""}, Vector3(-3.0, 0.1, 4.5), Vector3.ZERO)
	var sheet := Sheet.find_last(get_tree())
	await _wait(0.5)
	s.host_fetch_sheet(sheet)
	var left := 14.0
	while (s._busy.has("janitor") or sheet.global_position.y < 0.8) and left > 0.0:
		await _wait(0.1)
		left -= 0.1
	out["janitor_returns_dropped_sheets"] = sheet.global_position.y > 0.9 and Vector2(sheet.global_position.x, sheet.global_position.z).length() < 1.6
	var walk := s.find_path(OfficeStaff.HOMES["it"]["home"], Vector3(-7.5, 0, 5.0))
	out["characters_find_their_way"] = walk.size() > 20 and walk.all(func(at: Vector3) -> bool: return s.is_free(at))
	return out


## With an office ghost in the building: none of this gives them anything.
func host_ghost_run(ghost: int) -> Dictionary:
	var out := {}
	var s := _staff()
	var gp := Player.find(get_tree(), ghost)
	s.sent_log = []
	_calls().sent_log = []
	out["ghost_ignored_by_characters"] = ["janitor", "receptionist", "it", "intern"].all(func(id: String) -> bool: return s.host_talk(id, gp) == "ghost") and s.sent_log.is_empty()
	out["ghost_gets_no_dig_remark"] = not s.host_dig_remark(ghost)
	_calls().host_call("status", _lead())
	_calls().host_use("Intercom", ghost)
	out["ghost_cannot_answer_the_boss"] = _calls().host_answer(ghost, 0) == "" and _calls().sent_log.is_empty()
	clear()
	_calls().host_form(_lead())
	_calls().host_use("FormTray", ghost)
	out["ghost_cannot_file_forms"] = _calls().sent_log.is_empty() and not _calls().host_file(ghost, _calls()._form["answer"])
	clear()
	_chase().host_start()
	await _wait(0.3)
	_chase().host_touch(gp)
	out["ghost_cannot_stop_the_cat"] = _chase().active and _chase().prompt(ghost).contains("not impressed")
	_chase()._c_caught.rpc(1, _chase()._way(CatChase.BED, 0.1), _chase()._way(CatChase.HOLE, 0.1))
	out["ghost_is_never_a_target"] = not ghost in _dist()._eligible_peers()
	out["ghost_got_no_envelope"] = not _inv().sent_ids.has(ghost)
	return out


# --- screenshots -------------------------------------------------------------------------------------------------

func _look(p: Player, from: Vector3, at: Vector3) -> void:
	p.global_position = from
	var look: Vector3 = at - (from + Vector3.UP * Player.EYE_HEIGHT)
	p.set("_yaw", atan2(-look.x, -look.z))
	p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))


## P19-09. Run with --host --screenshot=... --p19_shots=chase: one chase over a fixed route, then a caught cat.
func _chase_shots(prefix: String, snap: Callable) -> void:
	var p := Player.find(get_tree(), 1)
	var d := _d()
	var c := _chase()
	d.request_propose("case_01")
	while Session.state != Session.State.INVESTIGATION:
		d._deadline_ms = Time.get_ticks_msec() - 1
		await _wait(0.2)
	await _wait(6.0)
	_look(p, Vector3(3.2, 0.05, -4.6), Vector3(3.75, 1.35, -6.5))
	await _wait(0.6)
	await snap.call(prefix + "_chase_nap.png")
	_look(p, Vector3(2.1, 0.05, -5.0), Vector3(1.5, 0.2, -6.7))
	await _wait(0.4)
	c.host_start()
	await _wait(0.5)
	await snap.call(prefix + "_chase_hole.png")
	# Let it run up to each spot, then hold the clock there while the picture is taken.
	var way: PackedVector3Array = c._cat_way["p"]
	var times: PackedFloat32Array = c._cat_way["t"]
	var shot := 0
	for i: int in range(2, way.size() - 1):
		if way[i].y < 0.5 or way[i + 1].y < 0.5 or way[i - 1].y > 0.5 or not c.active:
			continue
		var from := Vector3(way[i].x, 0.05, 0.0) + (Vector3(-1.9, 0, 3.0) if absf(way[i].x) < 2.0 else Vector3(-signf(way[i].x) * 1.6, 0, way[i].z + 2.0))
		_look(p, from, way[i].lerp(way[i + 1], 0.6) + Vector3(0, 0.1, 0))
		while (Time.get_ticks_msec() - c._start_ms) / 1000.0 < times[i] + 0.1:
			await get_tree().process_frame
		var hold := lerpf(times[i], times[i + 1], 0.6)
		for k: int in 3:
			c._start_ms = Time.get_ticks_msec() - int(hold * 1000)
			await get_tree().process_frame
		c._start_ms = Time.get_ticks_msec() - int(hold * 1000)
		await snap.call("%s_chase_desk%d.png" % [prefix, shot])
		shot += 1
	while c.active:
		await _wait(0.1)
	_look(p, Vector3(2.6, 0.05, -4.6), Vector3(1.5, 0.3, -6.5))
	await snap.call(prefix + "_chase_stare.png")
	_look(p, Vector3(-2.4, 0.05, 3.3), Vector3(0.0, 0.5, 0.5))
	await _wait(1.0)
	await snap.call(prefix + "_chase_after.png")
	c._reset()
	c.host_start()
	while c._cat_i < 4 or c.cat.position.z < -4.0:
		await get_tree().process_frame
	_look(p, Vector3(c.cat.position.x - 0.4, 0.05, c.cat.position.z + 1.7), c.cat.position + Vector3(0, 0.2, 0))
	c.host_touch(p)
	await _wait(0.8)
	await snap.call(prefix + "_chase_caught.png")
	ResumeStore.clear()


## Run with --host --screenshot=... --p19_shots. Starts case 006 as the only player.
func shots(prefix: String, snap: Callable) -> void:
	var p := Player.find(get_tree(), 1)
	var d := _d()
	var s := _staff()
	s.auto = false
	_dist().auto = false
	s._jobs.clear()
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	if OS.get_cmdline_user_args().has("--p19_shots=chase"):
		await _chase_shots(prefix, snap)
		return
	if OS.get_cmdline_user_args().has("--p19_shots=case"):
		await _case_shots(prefix, snap)
		return
	_look(p, Vector3(3.2, 0.05, 2.9), Vector3(4.2, 1.0, 5.6))
	await _wait(1.0)
	await snap.call(prefix + "_p19_front_desk.png")
	for who: Array in [["janitor", Vector3(-5.9, 0.05, 1.0)], ["it", Vector3(6.9, 0.05, 0.0)], ["intern", Vector3(1.0, 0.05, -4.4)], ["receptionist", Vector3(4.5, 0.05, 3.7)]]:
		var n: OfficeNpc = s.npcs[who[0]]
		var toward: Vector3 = (who[1] as Vector3) - n.target_pos
		n.target_yaw = atan2(-toward.x, -toward.z)
		_look(p, who[1], n.global_position + Vector3(0, 1.3, 0))
		s.host_say(who[0], "chat")
		await _wait(1.2)
		await snap.call("%s_p19_%s.png" % [prefix, who[0]])
	if OS.get_cmdline_user_args().has("--p19_shots"):
		await _case_shots(prefix, snap)


func _case_shots(prefix: String, snap: Callable) -> void:
	var p := Player.find(get_tree(), 1)
	var d := _d()
	var s := _staff()
	d.request_propose("case_06")
	while Session.state != Session.State.BRIEFING:
		d.request_skip()
		await _wait(0.2)
	await _wait(0.6)
	await snap.call(prefix + "_p19_briefing.png")
	while Session.state != Session.State.INVESTIGATION:
		d._deadline_ms = Time.get_ticks_msec() - 1
		await _wait(0.2)
	await _wait(6.0)
	_look(p, Vector3(6.9, 0.05, -3.3), Vector3(5.0, 0.4, -5.6))
	for i: int in 3:
		_inv()._enqueue({"title": "SHEET %d" % i, "text": "Lorem ipsum, detective.", "kind": "theory", "stamp": "", "eid": "", "role": ""})
	var left := 30.0
	while _trouble().tray_sheets().size() < 3 and left > 0.0:
		await _wait(0.5)
		left -= 0.5
	await snap.call(prefix + "_p19_out_tray.png")
	_trouble().host_scatter(1)
	await _wait(0.45)
	await snap.call(prefix + "_p19_scatter.png")
	_trouble().host_spill(1)
	_trouble().host_puddle(Vector3(-5.0, 0, 1.2))
	_look(p, Vector3(-3.6, 0.05, 2.6), Vector3(-5.1, 0.2, 1.1))
	await _wait(1.0)
	await snap.call(prefix + "_p19_puddle.png")
	_trouble()._c_crash.rpc(Roles.FORENSIC, 1)
	_look(p, Vector3(-5.6, 0.05, 4.0), Vector3(-6.0, 0.95, 2.3))
	await _wait(1.0)
	await snap.call(prefix + "_p19_crash.png")
	_trouble()._c_fixed.rpc(Roles.FORENSIC, 0)
	_trouble().host_deliver(1)
	await _wait(0.8)
	var desk := _trouble().desk_of(_trouble().parcel_role)
	_look(p, desk.to_global(Vector3(0.7, 0, 1.6)) * Vector3(1, 0, 1), desk.to_global(Vector3(0, 0.95, 0)))
	await _wait(0.8)
	await snap.call(prefix + "_p19_parcel.png")
	_dist().mood = "micromanager"
	_calls().host_call("status", 1)
	_look(p, Vector3(-1.3, 0.05, 1.7), Vector3(-1.05, 1.05, 0.0))
	await _wait(0.8)
	await snap.call(prefix + "_p19_status_call.png")
	_calls().host_use("Intercom", 1)
	await _wait(0.5)
	await snap.call(prefix + "_p19_status_question.png")
	(_office().get_node("SupervisorUI") as SupervisorUI).answer(_reply("hates"))
	await _wait(3.0)
	_look(p, Vector3(3.9, 0.05, 4.2), Vector3(4.0, 1.1, 5.4))
	_calls().host_use("FormTray", 1)
	await _wait(0.5)
	var ui := _office().get_node("SupervisorUI") as SupervisorUI
	ui.tick(0, 1)
	ui.tick(1, 2)
	await _wait(0.2)
	await snap.call(prefix + "_p19_form.png")
	ui.close()
	clear()
	s.host_visitor()
	await _wait(0.8)
	await snap.call(prefix + "_p19_visitor.png")
	_look(p, Vector3(-3.4, 0.05, 3.2), Vector3(0.5, 0.9, -2.0))
	_trouble().host_power_cut()
	await _wait(1.2)
	await snap.call(prefix + "_p19_power_cut.png")
	_look(p, Vector3(5.0, 0.05, 3.6), Vector3(4.1, 1.2, 6.0))
	await _wait(0.6)
	await snap.call(prefix + "_p19_power_cut_desk.png")
	ResumeStore.clear()  # the pretend case must not come up as unfinished business
