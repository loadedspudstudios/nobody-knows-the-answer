class_name P33Test
extends Node
## Phase 33 checks: both halves of a mini game always lead to one answer, each half only reaches its own role, a strike
## speeds the clock up, and two players really can solve one by telling each other what they see. --p33_shots takes the
## pictures. This node exists on every peer, so the clients can talk to whoever is the Lead.

const KINDS: Array[String] = ["lift", "fake", "faces", "match", "uv", "mix", "test", "ripped", "money", "camera", "record", "wave", "message", "witness", "tapes", "fits", "route", "nerves", "judge", "timeline", "lie"]
const STEP_OF: Dictionary = {"ripped": ["J2", 0], "match": ["J2", 1], "money": ["J3", 1], "camera": ["J4", 1], "record": ["J5", 0], "message": ["J5", 1], "witness": ["J6", 0], "tapes": ["J8", 0], "fits": ["J9", 0]}
const SEEDS: int = 120  # per kind and level

var _heard: Dictionary = {}  # role -> what they know about the judge
var _read: Dictionary = {}  # P33-16: role -> what they read out
var _told: Dictionary = {}  # "dig/try" -> the index the Lead said


func _scene() -> Node:
	return get_tree().current_scene


func _d() -> Director:
	return _scene().get_node("Director") as Director


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _mg() -> MiniGames:
	return _scene().get_node("MiniGames") as MiniGames


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _rng(what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = what.hash()
	return r


## The three pages everybody has, plus what the Lead may ask for.
static func case_file_pages(mg: MiniGames) -> int:
	var n := 3 if mg.gossip.is_empty() else 4
	for v: Dictionary in mg.notes.values():
		n += (v["sheets"] as Array).size()
	return n


# --- the puzzles themselves ------------------------------------------------------------------

## Follow the manual to the letter, for many layouts: there is always one thing left, and it's the answer.
func rules() -> Dictionary:
	var out := {}
	for kind: String in KINDS:
		var game := MiniGame.of(kind)
		var one := true
		var same := true
		var needed := true
		var spread := {}
		for level: int in 3:
			for n: int in SEEDS:
				var key := "%s/%d/%d" % [kind, level, n]
				var f := {"number": ["odd", "even"][n % 2], "stamp": CaseLibrary.STAMPS[n % 3], "weather": CaseLibrary.WEATHER.keys()[(n / 2) % 3], "victim": "Somebody", "gossip": {Roles.FORENSIC: n % 3, Roles.INTEL: (n / 3) % 3, Roles.FIELD: (n / 9) % 3}}
				if kind == "match":  # two kinds of sample per case, and the table is about one of them
					game.needs = ["print", MatchGame.TESTS[1 + n % 7]]
					game.want_page = game.needs[(n / 7) % 2]
				var pages := game.pages(level, _rng(key))
				var half := game.deal(level, _rng(key + "d"), pages, f)
				f["notes"] = half.get("notes", {})
				var got := game.left(pages, half["seen"], f)
				if got != [half["answer"]] or int(half["trap"]) == int(half["answer"]):
					one = false
					print("[p33] %s leaves %s, not %d" % [key, got, half["answer"]])
				same = same and str(game.deal(level, _rng(key + "d"), pages, f)) == str(half)
				spread[half["answer"]] = true
				if kind in ["lift", "faces", "uv", "money", "record"]:  # leaving out any step must leave more than one
					var page := game.page_for(pages, half["seen"])
					for k: int in (page["steps"] as Array).size():
						var less := page.duplicate()
						less["steps"] = (page["steps"] as Array).filter(func(s: Dictionary) -> bool: return s != page["steps"][k])
						needed = needed and game.left([less], half["seen"], f).size() > 1
		out["p33_%s_has_one_answer" % kind] = one
		out["p33_%s_is_dealt_the_same_again" % kind] = same
		out["p33_%s_needs_every_step" % kind] = needed and spread.size() >= 3
	var all_tiers := CaseTiers.all()
	var harder := true
	for i: int in range(1, all_tiers.size()):
		harder = harder and int(all_tiers[i]["mini"][0]) * 3 + int(all_tiers[i]["mini"][1]) >= int(all_tiers[i - 1]["mini"][0]) * 3 + int(all_tiers[i - 1]["mini"][1])
	out["p33_harder_drawers_have_harder_games"] = harder
	out["p33_the_lead_only_leads"] = range(2, 5).all(func(n: int) -> bool: return Roles.slots_for(n)[0] == [Roles.LEAD])
	return out


# --- the host, during a case -------------------------------------------------------------------

## Who was sent what so far. Call it before any test borrows a role.
func private() -> Dictionary:
	var d := _d()
	var games := _mg()
	var ok := not games.views_sent.is_empty()
	var manuals := {}
	for v: Dictionary in games.views_sent:
		ok = ok and v["role"] in d.roles.get(v["peer"], []) and not d.is_ghost(v["peer"])
		var text := JSON.stringify(v["data"])
		if v["what"] == "manual":
			manuals[v["peer"]] = true
			ok = ok and not ["\"seen\"", "\"answer\"", "\"marks\"", "\"items\"", "\"faces\":["].any(func(s: String) -> bool: return text.contains(s))
		elif v["what"] == "notes":
			ok = ok and (v["data"] as Dictionary).get("sheets", []).all(func(x: Dictionary) -> bool: return x["role"] in d.roles.get(v["peer"], [])) \
				and not ["\"answer\"", "\"steps\"", "\"map\""].any(func(x: String) -> bool: return text.contains(x))
		elif v["what"] == "gossip":
			ok = ok and (v["data"] as Dictionary).keys().all(func(r: String) -> bool: return r in d.roles.get(v["peer"], []))
		else:
			ok = ok and not ["\"rows\"", "\"answer\"", "\"trap\"", "\"steps\"", "\"map\""].any(func(s: String) -> bool: return text.contains(s))
	return {"p33_each_half_only_goes_to_its_role": ok, "p33_one_player_has_the_manual": manuals.size() == 1}


## P33-18: a dealt case. Every player has a set of the right size, everything they do is in it, the clues of the rest are
## already in the files of the roles they belong to, and the same team would get the same again.
func dealt() -> Dictionary:
	await _wait(0.8)
	var out := {}
	var d := _d()
	var inv := _inv()
	var c := d._current
	var tier := CaseTiers.of(int(c["difficulty"]))
	var all := CaseDealer.tasks_of(d._cases[c["id"]])
	var sizes := true
	var ids := {}
	for slot: Array in c["dealt"]:
		var lead: bool = all[slot[0]]["role"] == Roles.LEAD
		sizes = sizes and (slot.size() == int(tier["lead"]) if lead else slot.size() >= int(tier["tasks"][0]) and slot.size() <= int(tier["tasks"][1]))
		for id: String in slot:
			for part: String in all[id]["parts"]:
				ids[part] = true
	out["p33_everybody_gets_a_set_of_the_right_size"] = sizes and (c["dealt"] as Array).size() == clampi(d.roles.size(), 2, 4)
	out["p33_only_dealt_tasks_are_in_the_case"] = _mg()._games.keys().all(func(id: String) -> bool: return ids.has(id.get_slice("/", 0))) \
		and inv._digs_by_id.keys().all(func(id: String) -> bool: return ids.has(id)) and Casework.of(self)._jobs.keys().all(func(id: String) -> bool: return ids.has(id)) \
		and inv.my_tasks().size() == (c["dealt"] as Array).filter(func(slot: Array) -> bool: return all[slot[0]]["role"] in d.my_roles()).front().size()
	var handed := (c["evidence"] as Array).filter(func(e: Dictionary) -> bool: return e.get("handed", false))
	var fine := handed.size() > 0
	for e: Dictionary in handed:
		for peer: int in d.roles:
			fine = fine and ((e["id"] in inv.sent_ids[peer]) == (e["role"] in d.roles[peer]))
	out["p33_undealt_clues_are_handed_to_their_role"] = fine
	for id: String in all:
		var gives: String = all[id]["gives"]
		if gives != "" and not ids.has(id):
			fine = fine and handed.any(func(e: Dictionary) -> bool: return e["id"] == gives)
	out["p33_no_clue_is_lost"] = fine
	var again := CaseVariation.apply(d._cases[c["id"]], int(c["variant"]["seed"]))
	out.merge(_seats(inv.board_node(), inv))
	out["p33_the_same_team_gets_the_same_set"] = JSON.stringify(CaseDealer.deal(again, d.roles.size())["dealt"]) == JSON.stringify(c["dealt"])
	return out


## P33-19: everything says WHO, HOW or WHY, takes a free seat under that word and no other, and a small team starts with
## some of the seats taken. The board says why a thing won't stay, and never whether it is right.
func _seats(board: InvestigationBoard, inv: Investigation) -> Dictionary:
	var out := {}
	var ev: Array = inv._case["evidence"]
	out["p33_everything_has_a_big_word_on_it"] = _d()._cases.values().all(func(c: Dictionary) -> bool: return (c["evidence"] as Array).all(func(e: Dictionary) -> bool: return e.get("slot", "") in InvestigationBoard.SLOTS))
	var was := [board.items.duplicate(true), board.strings.duplicate(true), InvestigationBoard.seats]
	var fine := true
	var hung := true
	for n: int in [1, 2, 3]:
		board.items = {}
		board.strings = {}
		InvestigationBoard.seats = n
		board._bcast(&"_c_full", [board._state()])
		for slot: String in InvestigationBoard.SLOTS:
			var mine := ev.filter(func(e: Dictionary) -> bool: return e["slot"] == slot)
			var other: Dictionary = ev.filter(func(e: Dictionary) -> bool: return e["slot"] != slot)[n]
			var at := InvestigationBoard.slot_rect(slot).get_center()
			fine = fine and InvestigationBoard.slot_at(board.items[board._add_item(1, inv._sheet_data(other, false), at)]["p"]) == ""
			for i: int in n + 1:
				var iid := board._add_item(1, inv._sheet_data(mine[i], false), at)
				fine = fine and (InvestigationBoard.slot_at(board.items[iid]["p"]) == slot) == (i < n) and not InvestigationBoard.in_doubt(board.items[iid]["p"])
			fine = fine and board.filled(slot) == n
		board.items = {}
		inv._hang_handed(board)
		for slot: String in InvestigationBoard.SLOTS:
			hung = hung and board.filled(slot) == mini(maxi(0, n - maxi(1, _d().roles.size() - 1)), ev.filter(func(e: Dictionary) -> bool: return e.get("handed", false) and e["slot"] == slot).size())
	out["p33_a_thing_only_hangs_under_its_own_word"] = fine
	out["p33_small_teams_start_with_some_slots_filled"] = hung
	board.items = was[0]
	board.strings = was[1]
	InvestigationBoard.seats = was[2]
	board._bcast(&"_c_full", [board._state()])
	return out


## Pictures of the board of a dealt case, with a few things in the wrong and the right place. CASE=case_16, --deal.
func board_shots(prefix: String, snap: Callable) -> void:
	var d := _d()
	(_scene().get_node("LobbyUI") as Node).call("_close_resume")
	d.unlock_all = true
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t.merge({"panel": 0.2, "group": 0.2, "briefing": 0.5, "swap": 0.2, "investigation": 900.0, "results": 600.0}, true)
	d.request_propose(OS.get_environment("CASE") if OS.get_environment("CASE") != "" else "case_16")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(1.0)
	await snap.call(prefix + "_start.png")
	var station := _scene().get_node("StationUI")
	station.call("open", Roles.FIELD)
	await _wait(0.8)
	await snap.call(prefix + "_station.png")
	station.call("close")
	var inv := _inv()
	var board := inv.board_node()
	var bui := _scene().get_node("BoardUI")
	bui.call("open", board)
	bui.set("_dist", 6.2)
	bui.set("_pan", Vector2.ZERO)
	bui.call("_update_camera")
	await _wait(2.0)
	await snap.call(prefix + "_board.png")
	for e: Dictionary in inv._case["evidence"]:
		if board.find_eid(e["id"]) == "" and not e.get("hidden", false) and board.filled(e["slot"]) < InvestigationBoard.seats:
			var data := inv._sheet_data(e, false)
			data["no"] = int(inv._numbers.get_or_add(e["id"], inv._numbers.size() + 1))
			board._add_item(1, data, InvestigationBoard.slot_rect(e["slot"]).get_center())
	bui.set("_dist", 3.4)
	bui.set("_pan", Vector2(-0.6, -0.5))
	bui.call("_update_camera")
	await _wait(2.5)
	await snap.call(prefix + "_full.png")
	bui.call("close")


## Put a mini game and its dig back to the start.
func _fresh(id: String) -> void:
	var inv := _inv()
	(_mg()._games[id] as Dictionary).merge({"lock_ms": 0, "done": false, "last": ""}, true)
	(inv._dig_host[id] as Dictionary).merge({"used": {}, "lock_ms": 0, "done": false, "solved": false, "open": true}, true)
	for o: Dictionary in inv._digs_by_id[id]["options"]:
		for k: String in ["unlocks", "inconclusive"]:
			if o.has(k):
				inv._unlocked.erase(o[k])


func _of_kind(kind: String) -> String:
	for id: String in _mg()._games:
		if _mg()._games[id]["kind"] == kind and (_mg().is_on(id) or not _mg()._games[id].has("job")):
			return id
	return ""


func host_run() -> Dictionary:
	var out := {}
	var d := _d()
	var inv := _inv()
	var mg := _mg()
	var held: Array = inv._roles.get(1, [])
	var was := mg.host_snapshot({})
	var levels := mg._levels
	mg.host_deal(levels.merged({"lift": MiniGame.BRUTAL, "fake": MiniGame.EASY, "faces": MiniGame.TRICKY}, true))
	var id := _of_kind("lift")
	_fresh(id)
	var g: Dictionary = mg._games[id]
	g["try"] = 0
	mg._lay_out(id)
	mg.strikes = 0
	d.host_set_rate(1.0)
	var other := func() -> int:  # neither the right one nor the smudged one
		return range(7).filter(func(i: int) -> bool: return not i in [int(g["half"]["answer"]), int(g["half"]["trap"])])[0]
	inv._roles[1] = [Roles.LEAD]
	out["p33_the_lead_cannot_answer"] = not mg.host_answer(1, id, 0, int(g["half"]["answer"])) and not g["done"] and mg.strikes == 0
	inv._roles[1] = [Roles.FORENSIC]
	inv.request_dig(id, 0)
	out["p33_no_way_round_the_game"] = (inv._dig_host[id]["used"] as Dictionary).is_empty()
	var before := str(g["half"])
	var left := d.time_left()
	mg.host_answer(1, id, 0, other.call())
	out["p33_wrong_is_a_strike_and_a_new_table"] = mg.strikes == 1 and int(g["try"]) == 1 and str(g["half"]) != before and int(g["lock_ms"]) > Time.get_ticks_msec()
	out["p33_a_strike_only_speeds_the_clock_up"] = is_equal_approx(d.clock_rate, 1.1) and absf(d.time_left() - left) < 0.5
	mg.host_answer(1, id, 1, int(g["half"]["answer"]))
	var locked: bool = not g["done"]
	g["lock_ms"] = 0
	mg.host_answer(1, id, 0, int(g["half"]["answer"]))
	out["p33_late_and_locked_answers_do_nothing"] = locked and not g["done"] and mg.strikes == 1
	for i: int in 3:
		g["lock_ms"] = 0
		mg.host_answer(1, id, int(g["try"]), other.call())
	var t0 := d.time_left()
	var began := Time.get_ticks_msec()
	await _wait(1.0)
	var ran := (t0 - d.time_left()) / ((Time.get_ticks_msec() - began) / 1000.0)  # per real second: a slow machine waits longer
	out["p33_three_strikes_is_the_most"] = mg.strikes == 3 and is_equal_approx(d.clock_rate, 1.3) and ran > 1.2 and ran < 1.4
	# a saved case comes back with the same table
	var saved: Dictionary = JSON.parse_string(JSON.stringify(mg.host_snapshot({})))
	before = str(g["half"])
	g["try"] = 0
	mg.strikes = 0
	d.host_set_rate(1.0)
	mg.host_restore(saved, {})
	out["p33_a_saved_case_keeps_table_and_strikes"] = str(g["half"]) == before and mg.strikes == 3 and is_equal_approx(d.clock_rate, 1.3)
	_fresh(id)
	mg.host_answer(1, id, int(g["try"]), int(g["half"]["trap"]))
	out["p33_the_smudged_one_proves_nothing"] = bool(g["done"]) and inv._dig_host[id]["done"] and not inv._dig_host[id]["solved"]
	_fresh(id)
	mg.host_answer(1, id, int(g["try"]), int(g["half"]["answer"]))
	out["p33_the_right_one_solves_the_task"] = bool(g["done"]) and inv._dig_host[id]["solved"]
	# finding the witness is what lets anybody ring them
	inv._roles[1] = [Roles.FIELD]
	var face := _of_kind("faces")
	var work := _scene().get_node("Casework") as Casework
	var j: Dictionary = work._jobs.values().filter(func(x: Dictionary) -> bool: return str(x.get("after", "")) == face)[0]
	var st: Dictionary = work._st[j["id"]]
	st["open"] = false
	var steps_was := int(st["step"])
	work.host_step(1, j["id"], steps_was, 0)
	var shut := int(st["step"]) == steps_was
	st["step"] = 0
	mg.views_sent.clear()
	_fresh(face)
	mg.host_answer(1, face, int(mg._games[face]["try"]), int(mg._games[face]["half"]["answer"]))
	out["p33_find_the_witness_then_ring_them"] = shut and st["open"] and mg.views_sent.any(func(v: Dictionary) -> bool: return v["what"] == "game" and v["data"]["id"] == j["id"] + "/0")
	st["step"] = steps_was
	out.merge(await _things())
	# P33-15: something happens to the manual
	inv._roles[1] = [Roles.LEAD]
	inv._dig_host["D4"].merge({"open": true}, true)
	mg._games["D4"]["done"] = false
	mg._spoiled = {}  # the office may just have spilled something of its own
	mg.spoiled = {}
	var fine := true
	for way: int in 2:
		fine = fine and mg.host_spoil(way) and mg.spoiled.get("way", -1) == way
		mg.request_mended()
		fine = fine and mg.spoiled.is_empty() and mg._spoiled.is_empty()
	out["p33_the_lead_rescues_the_manual"] = fine
	var others: Array = d.roles.keys().filter(func(p: int) -> bool: return p != 1)
	var seats := inv._roles
	inv._roles = {1: [Roles.LEAD]}  # the host only borrowed the Lead's seat
	if not others.is_empty():
		mg.host_spoil(2)
		mg.request_mended()
		var still := not mg._spoiled.is_empty()
		var pal := Player.find(get_tree(), int(mg._spoiled["helper"]))
		var me := Player.find(get_tree(), 1)
		var from := me.global_position
		var t := 0.0
		while not mg._spoiled.is_empty() and t < 4.0:
			me.global_position = pal.global_position + Vector3(0.6, 0, 0)
			await _wait(0.1)
			t += 0.1
		me.global_position = from
		out["p33_a_torn_page_needs_the_teammate"] = still and mg._spoiled.is_empty()
	inv._roles = seats
	# the Lead drops out: whoever takes over keeps no evidence role while there is somebody else to have it
	var roles_was := d.roles
	d.roles = {101: [Roles.LEAD], 102: [Roles.FORENSIC], 103: [Roles.INTEL], 104: [Roles.FIELD]}
	var players_was := Net.players
	Net.players = {101: {}, 102: {}, 103: {}, 104: {}}
	out["p33_evidence_never_goes_to_the_lead"] = not 101 in d.hand_over_to(103) and 102 in d.hand_over_to(103)
	var anybody := d.hand_over_to(101).size() == 3
	d.roles.erase(101)
	out["p33_a_new_lead_hands_their_evidence_on"] = anybody and d._spare_hands(102) in [103, 104]
	Net.players = players_was
	d.roles = roles_was
	# and leave the office as it was
	inv._roles[1] = held
	work.host_sync_to(1)
	mg.host_deal(levels)
	mg.host_restore(was, {})
	mg._c_strikes.rpc(0, "")
	d.host_set_rate(1.0)
	return out


## P33-23: the TV, the oscilloscope and the face board are used by hand, and are nowhere on the computer.
func _things() -> Dictionary:
	var out := {}
	var d := _d()
	var inv := _inv()
	var mg := _mg()
	var me := Player.find(get_tree(), 1)
	var ui := _scene().get_node("GadgetUI") as GadgetUI
	var station := _scene().get_node("StationUI")
	var held: Array = inv._roles[1]
	var work := _scene().get_node("Casework") as Casework
	var steps := work._st.duplicate(true)
	var digs := inv._dig_host.duplicate(true)
	var all_roles := d.roles
	d.roles = d.roles.duplicate()
	var things: Dictionary = {}
	for n: Node in get_tree().get_nodes_in_group("gadgets"):
		things[(n as Gadget).kind] = n
	out["p33_every_thing_is_there"] = Gadget.WHAT.keys().all(func(k: String) -> bool: return things.has(k)) and things.size() == Gadget.WHAT.size() \
		and MiniGames.THING.values().all(func(k: String) -> bool: return MiniGames.WHERE.has(k) and things.has(k))
	var opens := true
	var hidden := true
	for kind: String in MiniGames.THING:
		var id: String = mg._games.keys().filter(func(k: String) -> bool: return mg._games[k]["kind"] == kind and not k.begins_with("J1/"))[0]  # J1 stays in the lab
		var g: Dictionary = mg._games[id]
		inv._roles[1] = [g["role"]]
		if g.has("job"):
			work._st[g["job"]].merge({"open": true, "done": false, "step": g["step"]}, true)
		else:
			(inv._dig_host[id] as Dictionary).merge({"open": true, "done": false}, true)
		g["done"] = false
		work.host_sync_to(1)
		mg.host_sync_to(1)
		var thing := things[MiniGames.THING[kind]] as Gadget
		d.roles[1] = [Roles.LEAD if g["role"] != Roles.LEAD else Roles.FIELD]  # not theirs
		thing.host_interact(me)
		var refused := not ui.is_open() and not thing.get_prompt(me).contains(Gadget.WHAT[thing.kind][2])
		d.roles[1] = [g["role"]]
		var trouble := _scene().get_node("Interruptions") as Interruptions
		trouble.crashed[g["role"]] = 1  # the computer is down, this isn't
		thing.host_interact(me)
		trouble.crashed.erase(g["role"])
		opens = opens and refused and ui.is_open() and thing.waiting() and thing.get_prompt(me) == "[E] " + str(Gadget.WHAT[thing.kind][2])
		if kind == "tapes":
			out["p33_a_tape_goes_into_the_vcr_by_hand"] = await _try_the_vcr(ui)
		ui.close()
		ui.open(thing.kind, id.get_slice("/", 0))  # there may be more to do there than this
		if kind == "lift":
			out["p33_the_evidence_goes_under_the_microscope"] = await _try_the_microscope(ui)
		if kind == "match":
			out["p33_a_slide_goes_under_the_lens"] = await _try_the_slides(ui)
		if kind == "mix":
			out["p33_the_bottles_are_poured_by_hand"] = await _try_the_bottles(ui)
		ui.close()
		station.call("open", g["role"])
		station.call("_show_tool", g["tool"])
		hidden = hidden and not (station.get("_list") as Node).get_children().any(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.get_meta("id", "") == id.get_slice("/", 0))
		station.call("close")
	out["p33_the_thing_opens_its_own_screen"] = opens
	out["p33_and_it_is_not_on_the_computer"] = hidden
	d.roles = all_roles
	inv._roles[1] = held
	for id: String in steps:
		(work._st[id] as Dictionary).merge(steps[id], true)
	for id: String in digs:
		(inv._dig_host[id] as Dictionary).merge(digs[id], true)
	return out


const STAND: Dictionary = {"tv": [Vector3(0.75, 0.05, 1.6), 0.95], "chem": [Vector3(1.7, 0.05, 0.5), 0.95], "map": [Vector3(1.5, 0.05, 0.2), 0.3], "files": [Vector3(-1.5, 0.05, 0.4), 0.9], "manual": [Vector3(0.1, 0.05, 1.2), 0.1],
	"pad": [Vector3(0.0, 0.05, 1.2), 0.1], "judge": [Vector3(0.0, 0.05, 1.5), 0.1]}


func _table(ui: Node) -> MiniView.Table:
	return ui.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is MiniView.Table and not c.is_queued_for_deletion())[0] as MiniView.Table


## A hand on a table: down 1 presses, 0 lets go, -1 only moves (2: with the button held).
func _mouse(on: MiniView.Table, at: Vector2, down: int) -> void:
	var ev: InputEventMouse = InputEventMouseMotion.new() if down < 0 or down == 2 else InputEventMouseButton.new()
	ev.position = at
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down > 0 else 0
	if ev is InputEventMouseButton:
		(ev as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(ev as InputEventMouseButton).pressed = down == 1
	on._gui_input(ev)


## P33-24: out of the bag and onto the stage; nothing can be lifted until it is brushed clean; turning brings the next mark.
func _try_the_microscope(ui: GadgetUI) -> bool:
	var t := _table(ui) as MicroscopeTables.Lift
	var bagged := not t._on and t.pick == -1
	_mouse(t, t.BAG.get_center(), 1)
	_mouse(t, t.STAGE.get_center(), -1)
	_mouse(t, t.STAGE.get_center(), 0)
	await _wait(0.2)
	var dirty := t._on and t.pick == -1
	for pass_n: int in 4:
		for y: int in 9:
			for x: int in 7:
				_mouse(t, t.EYE + Vector2(-150 + x * 50, -200 + y * 50), 2)
		await _wait(0.16)
	var first := t.pick
	_mouse(t, t.RIGHT.get_center(), 1)
	_mouse(t, t.RIGHT.get_center(), 0)
	await _wait(1.0)
	return bagged and dirty and first == 0 and t.middle() == 1 and t.pick == -1


func _try_the_slides(ui: GadgetUI) -> bool:
	var t := _table(ui) as MicroscopeTables.Match
	var none := t.pick == -1
	_mouse(t, t.spots[1].get_center(), 1)
	_mouse(t, t.EYES[0], -1)
	_mouse(t, t.EYES[0], 0)
	var dropped := t.pick == -1 and t._held == -1
	_mouse(t, t.spots[1].get_center(), 1)
	_mouse(t, t.EYES[1], -1)
	_mouse(t, t.EYES[1], 0)
	return none and dropped and t.pick == 1 and t._in != null


func _try_the_bottles(ui: GadgetUI) -> bool:
	var t := _table(ui) as ChemTable
	var ok := t.pick == -1
	_mouse(t, t.spots[0].get_center(), 1)
	_mouse(t, Vector2(300, 450), -1)
	_mouse(t, Vector2(300, 450), 0)
	ok = ok and t._order.is_empty() and t._held == -1
	for i: int in range(t.spots.size() - 1, -1, -1):
		_mouse(t, t.spots[i].get_center(), 1)
		_mouse(t, t.GLASS.get_center(), -1)
		_mouse(t, t.GLASS.get_center(), 0)
		await _wait(t.POUR_S + 0.15)
	ok = ok and t.pick == MixGame.number_of(range(t.spots.size() - 1, -1, -1))
	_mouse(t, t.spots[t.spots.size() - 1].get_center(), 1)  # the first one out again, and all the rest with it
	return ok and t._order.is_empty() and t.pick == -1


func _try_the_vcr(ui: GadgetUI) -> bool:
	var tv := _table(ui) as MiniView.Telly
	var mouse := func(at: Vector2, down: int) -> void: _mouse(tv, at, down)
	var tape := tv.spots[0].get_center()
	var empty := tv._tape == -1 and tv.pick == -1
	mouse.call(tape, 1)
	mouse.call(MiniView.Telly.SCREEN.get_center(), -1)
	mouse.call(MiniView.Telly.SCREEN.get_center(), 0)
	var dropped := tv._held == -1 and tv._tape == -1
	mouse.call(tape, 1)
	mouse.call(MiniView.Telly.VCR.get_center(), -1)
	mouse.call(MiniView.Telly.VCR.get_center(), 0)
	var early := not tv.usable(tv._picks.size())
	await _wait(MiniView.Telly.SLIDE_S + MiniView.Telly.NOISE_S + 0.3)
	return empty and dropped and tv._tape == 0 and early and tv.usable(tv._picks.size())


# --- clients: two people talking -----------------------------------------------------------------

func _lead() -> int:
	for p: int in _d().roles:
		if Roles.LEAD in (_d().roles[p] as Array):
			return p
	return 0


@rpc("any_peer", "call_local", "reliable")
func _i_see(id: String, attempt: int, kind: String, seen: Dictionary) -> void:
	## On the Lead's machine: look it up with what the Lead has, which is the manual and the case folder.
	for ch: Dictionary in _mg().manual:
		if ch["kind"] == kind:
			var b := _d().case_public
			var f := {"number": "odd" if int(b["number"]) % 2 == 1 else "even", "stamp": b["stamp"], "weather": b["weather"]}
			var got := MiniGame.of(kind).left(ch["pages"], seen, f)
			_take_that_one.rpc_id(multiplayer.get_remote_sender_id(), id, attempt, got[0] if got.size() == 1 else -1)


@rpc("any_peer", "call_local", "reliable")
func _take_that_one(id: String, attempt: int, index: int) -> void:
	_told["%s/%d" % [id, attempt]] = index


@rpc("any_peer", "call_local", "reliable")
func _what_judge() -> void:
	_i_heard.rpc_id(multiplayer.get_remote_sender_id(), _mg().gossip)


@rpc("any_peer", "call_local", "reliable")
func _i_heard(knows: Dictionary) -> void:
	_heard.merge(knows)


## P33-16: everybody reads their pages out.
@rpc("any_peer", "call_local", "reliable")
func _read_it_out(id: String) -> void:
	_i_read.rpc_id(multiplayer.get_remote_sender_id(), (_mg().notes.get(id, {}) as Dictionary).get("sheets", []))


@rpc("any_peer", "call_local", "reliable")
func _i_read(sheets: Array) -> void:
	for x: Dictionary in sheets:
		(_read.get_or_add(x["role"], []) as Array).append(x)


## Tell the Lead what is on the table and do what they say.
func solve(g: Dictionary) -> void:
	var mg := _mg()
	var key := "%s/%d" % [g["id"], g["try"]]
	_i_see.rpc_id(_lead(), g["id"], g["try"], g["kind"], g["seen"])
	var t := 0.0
	while not _told.has(key) and t < 5.0:
		await _wait(0.1)
		t += 0.1
	mg.request_answer.rpc_id(1, g["id"], g["try"], int(_told.get(key, -1)))
	t = 0.0
	while not mg.mine(g["id"]).get("done", false) and t < 5.0:
		await _wait(0.1)
		t += 0.1


## A client plays every mini game it has by telling the Lead what it sees.
func play(mine: Array) -> Dictionary:
	var mg := _mg()
	var out := {"p33_only_the_lead_has_the_manual": (Roles.LEAD in mine) == (not mg.manual.is_empty()),
		"p33_only_my_games": mg.games.all(func(g: Dictionary) -> bool: return g["role"] in mine)}
	if Roles.LEAD in mine:
		out["p33_the_lead_has_no_evidence"] = mg.games.all(func(g: Dictionary) -> bool: return g["role"] == Roles.LEAD) and mg.gossip.is_empty()
		for g: Dictionary in mg.games.filter(func(x: Dictionary) -> bool: return not x["done"]):  # P33-15: only the team knows this judge
			_heard = {}
			_read = {}
			_what_judge.rpc()
			_read_it_out.rpc(g["id"])
			var f: Dictionary = {"number": "odd" if int(_d().case_public["number"]) % 2 == 1 else "even", "weather": _d().case_public["weather"]}
			var enough := func() -> bool:
				match str(g["kind"]):
					"judge":
						return _heard.size() == 3
					"timeline":
						return _read.values().reduce(func(n: int, x: Array) -> int: return n + (x[0]["lines"] as Array).size(), 0) == (g["seen"]["what"] as Array).size()
				return _read.values().reduce(func(n: int, x: Array) -> int: return n + x.size(), 0) == (g["seen"]["sheets"] as Array).size()
			var t := 0.0
			while not enough.call() and t < 5.0:
				await _wait(0.1)
				t += 0.1
			var got: Array = [-1]
			if enough.call():
				got = MiniGame.of(g["kind"]).left(mg.manual.filter(func(c: Dictionary) -> bool: return c["kind"] == g["kind"])[0]["pages"], g["seen"], f.merged({"gossip": _heard, "notes": _read}))
			mg.request_answer.rpc_id(1, g["id"], g["try"], got[0] if got.size() == 1 else -1)
			t = 0.0
			while not mg.mine(g["id"]).get("done", false) and t < 5.0:
				await _wait(0.1)
				t += 0.1
			out["p33_the_team_convinces_the_judge" if g["kind"] == "judge" else "p33_the_team_helps_with_the_%s" % g["kind"]] = mg.mine(g["id"]).get("done", false)
		return out
	var solved := true
	var tried: Array = []
	while true:  # solving one can open the next
		var todo := mg.games.filter(func(x: Dictionary) -> bool: return x["tool"] != "evidence_exam" and not x["done"] and not x["id"] in tried)  # the exam table is a walk away
		if todo.is_empty():
			break
		var g: Dictionary = todo[0]
		tried.append(g["id"])
		await solve(g)
		solved = solved and mg.mine(g["id"]).get("done", false)
	if not mg.games.is_empty():
		out["p33_two_halves_solve_it"] = solved
	return out


# --- screenshots: --p33_shots ------------------------------------------------------------------------

func shots(prefix: String, snap: Callable) -> void:
	var d := _d()
	var mg := _mg()
	(_scene().get_node("LobbyUI") as Node).call("_close_resume")
	d.unlock_all = true
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t.merge({"panel": 0.2, "group": 0.2, "briefing": 0.5, "swap": 0.2, "investigation": 900.0, "results": 600.0}, true)
	d.request_propose(OS.get_environment("CASE") if OS.get_environment("CASE") != "" else "case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.8)
	var station := _scene().get_node("StationUI")
	var book := _scene().get_node("ManualUI") as ManualUI
	var exam := _scene().get_node("ExamUI") as ExamUI
	var only: PackedStringArray = OS.get_environment("KINDS").split(",", false)
	if only.is_empty() or "things" in only:  # P33-23: what you see before you press [E]
		var me := Player.find(get_tree(), 1)
		for n: Node in get_tree().get_nodes_in_group("gadgets"):
			var at := (n as Node3D).global_position
			var spot: Array = STAND.get((n as Gadget).kind, [Vector3(0.1, 0.05, 1.0), 0.1])  # where to stand, and how high to look
			var from := at * Vector3(1, 0, 1) + (spot[0] as Vector3)
			me.global_position = from
			var to := at + Vector3(0, spot[1], 0) - (from + Vector3(0, (me.get("_camera") as Node3D).global_position.y - me.global_position.y, 0))
			me.set("_yaw", atan2(-to.x, -to.z))
			me.set("_pitch", atan2(to.y, Vector2(to.x, to.z).length()))
			await _wait(0.8)
			await snap.call("%s_thing_%s.png" % [prefix, (n as Gadget).kind])
	for level: int in 3:
		if only == PackedStringArray(["things"]):
			break
		mg.host_deal({"lift": level, "fake": level, "faces": level, "match": level, "uv": level, "mix": level, "test": level, "ripped": level, "money": level, "camera": level, "record": level, "wave": level, "message": level, "witness": level, "tapes": level, "fits": level, "route": level, "nerves": level, "judge": level, "timeline": level, "lie": level})
		for kind: String in KINDS:
			if not only.is_empty() and not kind in only:
				continue
			if kind == "nerves":
				await _interview(prefix, level, snap)
				continue
			if kind == "uv":
				exam._open["J1"] = true
				exam._on_open("J1")
				await _wait(0.6)
				var seen: Dictionary = mg.mine("J1/0")["seen"]
				for i: int in 2:
					P25Test._turn_to(exam._mat, ExamUI._at(seen["at"][i]))
					await _wait(0.2)
					exam._over._mouse = exam._mat.spot_at(ExamUI._at(seen["at"][i])) + Vector2(14, 10)
					await _wait(0.3)
					await snap.call("%s_uv_%d_%d.png" % [prefix, level, i])
				exam.close()
				continue
			if kind in STEP_OF:
				(_scene().get_node("Casework") as Casework)._st[STEP_OF[kind][0]].merge({"step": STEP_OF[kind][1], "open": true}, true)
				mg.host_sync_to(1)
				(_scene().get_node("Casework") as Casework).host_sync_to(1)
			var id := _of_kind(kind)
			if not mg.is_on(id):  # a teammate usually asks for this one
				_inv()._open_dig(_inv()._digs_by_id[id])
			var g := mg.mine(id)
			var screen := station
			if MiniGames.THING.has(kind):
				screen = _scene().get_node("GadgetUI")
				screen.call("open", MiniGames.THING[kind], id.get_slice("/", 0))
			else:
				station.call("open", g["role"])
				station.call("_show_tool", g["tool"], id.get_slice("/", 0))
			await _wait(0.4)
			if kind == "tapes":
				var tv := screen.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is MiniView.Telly)[0] as MiniView.Telly
				await snap.call("%s_tapes_%d_empty.png" % [prefix, level])
				tv._held = 0
				tv._mouse = Vector2(470, 400)
				tv.set_process_input(false)
				await _wait(0.1)
				await snap.call("%s_tapes_%d_grab.png" % [prefix, level])
				tv._held = -1
			if kind in ["match", "mix", "ripped", "money", "record", "wave", "message", "witness", "tapes", "fits", "route", "judge", "timeline", "lie"]:
				for c: Node in screen.find_children("*", "Control", true, false):
					if c is MiniView.Table:
						(c as MiniView.Table).press(0)
						if kind in ["timeline", "lie"]:
							(c as MiniView.Table).press(2)
						if kind == "witness":  # and on to what they say next
							(c as MiniView.Table).press(4)
						(c as MiniView.Table).queue_redraw()
				await _wait(2.0 if kind == "tapes" else 0.2)
			if kind == "lift":
				await snap.call("%s_%s_%d_dirty.png" % [prefix, kind, level])
				for c: Node in screen.find_children("*", "Control", true, false):
					if c is MicroscopeTables.Lift:
						(c as MicroscopeTables.Lift).load_it()
						(c as MicroscopeTables.Lift).clean()
				await _wait(0.2)
			await snap.call("%s_%s_%d.png" % [prefix, kind, level])
			screen.call("close")
			if kind in ["timeline", "lie"]:
				_scene().get_node("LobbyUI").call("_case_file_key")
				await _wait(0.6)
				(_scene().get_node("LobbyUI").get("_folder") as CaseFile).show_page(4 if kind == "timeline" else 7)
				await _wait(0.4)
				await snap.call("%s_notes_%s_%d.png" % [prefix, kind, level])
				_scene().get_node("LobbyUI").call("_case_file_key")
				await _wait(0.3)
				if kind == "timeline" and level == 0:  # what the gap is worth
					var won: Dictionary = mg._games[id]
					station.call("open", g["role"])
					station.call("_show_tool", g["tool"], id)
					mg.host_answer(1, id, int(won["try"]), int(won["half"]["answer"]))
					await _wait(0.4)
					await snap.call(prefix + "_timeline_done.png")
					station.call("close")
					_fresh(id)
		book.open()
		for ch: int in mg.manual.size():
			if not only.is_empty() and not mg.manual[ch]["kind"] in only:
				continue
			for p: int in (mg.manual[ch]["pages"] as Array).size():
				book.turn_to(ch, p)
				await _wait(0.3)
				await snap.call("%s_manual_%d_%s_%d.png" % [prefix, level, mg.manual[ch]["kind"], p])
		if only.is_empty() or "spoiled" in only:  # P33-15
			for way: int in 3 if level == 1 else 0:
				mg._c_spoiled({"kind": "lift", "way": way})
				book.turn_to(range(mg.manual.size()).filter(func(i: int) -> bool: return mg.manual[i]["kind"] == "lift")[0], 0)
				await _wait(0.3)
				await snap.call("%s_spoiled_%d.png" % [prefix, way])
			mg._c_spoiled({})
		book.close()
	# the folder, a strike, and what a solved one looks like
	var lift := _of_kind("lift")
	var h: Dictionary = mg._games[lift]
	station.call("open", Roles.FORENSIC)
	station.call("_show_tool", h["tool"], lift)
	mg.host_answer(1, lift, int(h["try"]), range(7).filter(func(i: int) -> bool: return not i in [int(h["half"]["answer"]), int(h["half"]["trap"])])[0])
	await _wait(0.5)
	await snap.call(prefix + "_strike.png")
	h["lock_ms"] = 0
	mg.host_answer(1, lift, int(h["try"]), int(h["half"]["answer"]))
	await _wait(0.5)
	await snap.call(prefix + "_solved.png")
	station.call("close")
	await _wait(0.3)
	await snap.call(prefix + "_hud.png")
	_scene().get_node("LobbyUI").call("_case_file_key")
	await _wait(0.6)
	await snap.call(prefix + "_folder.png")
	(_scene().get_node("LobbyUI").get("_folder") as CaseFile).show_page(3)
	await _wait(0.4)
	await snap.call(prefix + "_folder_judge.png")


## The two sides of the glass, one picture each.
func _interview(prefix: String, level: int, snap: Callable) -> void:
	var iv := _scene().get_node("Interrogation") as Interrogation
	var who: Dictionary = _d()._current["suspects"][level]
	iv._iv = {"peer": 1, "phase": "question", "round": 0, "asked": -1, "near": -1, "hits": 0, "slips": 0, "note": "", "log": [], "result": "", "sid": who["id"], "index": level, "name": who["name"]}
	iv._push_talk(true)
	await _wait(0.4)
	await snap.call("%s_nerves_%d.png" % [prefix, level])
	(_scene().get_node("InterviewUI") as InterviewUI).close()
	for i: int in 3:
		iv._iv["near"] = i
		iv._send_observer(1)
		await _wait(0.3)
		await snap.call("%s_glass_%d_%d.png" % [prefix, level, i])
	iv._iv = {}
	iv._c_observer({})


# --- screenshots: --p33_desks (P33-17) ------------------------------------------------------------------

## Every desk with the new models on it, from above and from the chair.
func desks(prefix: String, snap: Callable) -> void:
	(_scene().get_node("LobbyUI") as Node).call("_close_resume")
	(_scene().get_node("HUD") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	_scene().add_child(cam)
	cam.fov = 60
	cam.current = true
	for id: String in ["LeadDesk", "IntelDesk", "FieldDesk", "ForensicBench"]:
		var desk := (_scene().find_child(id, true, false) as Node3D).global_transform
		for v: Array in [["top", Vector3(0, 2.4 if id == "LeadDesk" else 3.0, 0.4)], ["seat", Vector3(0.1, 1.7, 1.5)], ["room", Vector3(1.6, 2.0, 3.4)]]:
			cam.global_position = desk * (v[1] as Vector3)
			cam.look_at(desk * Vector3(0, 0.7, 0))
			await _wait(0.4)
			await snap.call("%s_%s_%s.png" % [prefix, id, v[0]])
	cam.queue_free()
