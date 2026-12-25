class_name MiniGames
extends Node
## Phase 33: the mini games that need two people (docs/09_Role_Mini_Games.md). One player has the evidence in front of
## them, the Lead has the manual, and neither half is any use alone. Each one stands in for a dig of the case, or for one
## step of a lab job (its id is then "J1/0"): a right answer solves it, a wrong one is a strike and lays it out afresh.
##
## Host-authoritative and private: the host deals both halves (MiniGame) and judges the answer. The evidence half goes
## only to whoever holds the dig's role, the manual only to whoever holds the Lead, and ghosts get neither. The answer
## never leaves the host.

signal games_changed(id: String)
signal manual_changed
signal strikes_changed
signal spoiled_changed

const KIND_OF: Dictionary = {"lift": "lift", "crossref": "fake", "faces": "faces", "labtest": "mix", "phone": "wave", "travel": "route", "warrant": "judge", "timeline": "timeline", "lie": "lie"}  # dig action -> mini game
const SECOND_LAB: Array[String] = ["D17", "D18"]  # the labtest a teammate asks for: Run the right test
const STEP_KIND: Dictionary = {"compare": "match", "uv": "uv", "ripped": "ripped", "money": "money", "camera": "camera", "record": "record", "message": "message", "phone": "witness", "tape": "tapes", "fits": "fits"}  # job step -> mini game
## P33-23 to P33-26: played on a thing in the office (Gadget), not on a computer: mini game -> which thing.
const THING: Dictionary = {"wave": "scope", "tapes": "tv", "faces": "faces", "lift": "microscope", "match": "microscope", "ripped": "microscope", "mix": "chem", "test": "chem",
	"witness": "phone", "fits": "clipboard", "route": "map", "fake": "cards", "record": "files", "message": "files", "judge": "judge", "timeline": "pad", "lie": "pad"}
const WHERE: Dictionary = {"scope": "on the oscilloscope", "tv": "on the TV", "faces": "on the face board", "microscope": "at the microscope", "chem": "in the chemistry lab",
	"phone": "on the phone", "clipboard": "on the clipboard", "map": "on the wall map", "cards": "in the card tray", "files": "in the filing cabinet", "judge": "on the phone", "pad": "on the notepad"}
const JOB_KIND: Dictionary = {"scene": "tapes", "compare": "match", "witness": "witness", "identify": "fits", "search": "record"}  # jobs that are done on one thing from start to finish
const WRONG_LOCK_S: float = 8.0
const MAX_STRIKES: int = 3
const SCRAP_RANGE: float = 2.0  # P33-15: close enough to hand over half a page
const CLOCK_RATE: Array[float] = [1.0, 1.1, 1.2, 1.3]  # how fast the case clock runs after each strike

# --- this peer (never anybody else's half) ---
var games: Array = []  # views, see _view()
var manual: Array = []  # chapters: [{kind, role, title, pages}]
var gossip: Dictionary = {}  # P33-15: what this player knows about the judge: role -> which of the three
var notes: Dictionary = {}  # P33-16: what this player can read out for the Lead: game id -> {kind, sheets: [{head, lines}]}
var spoiled: Dictionary = {}  # P33-15: the page of the Lead's manual that can't be read right now: {kind, way}
var scrap: bool = false  # P33-15: the other half of that page is stuck to this player's shoe
# --- everybody ---
var strikes: int = 0

# --- host only ---
var views_sent: Array = []  # [{peer, what, data}] (autotest privacy check)
var facts: Dictionary = {}
var _games: Dictionary = {}  # dig id -> {kind, role, tool, title, level, try, lock_ms, last, done, half}
var _pages: Dictionary = {}  # kind -> pages
var _levels: Dictionary = {}  # kind -> level
var _seed: String = ""
var _spoiled: Dictionary = {}  # {kind, way, helper}
var _near_s: float = 0.0
var _told_shoe: int = 0  # who knows about their shoe


static func of(n: Node) -> MiniGames:
	return n.get_tree().current_scene.get_node_or_null("MiniGames") as MiniGames


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _work() -> Casework:
	return get_parent().get_node("Casework") as Casework


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _games.is_empty()


## This peer's own copy of a mini game ({} if it isn't theirs).
func mine(id: String) -> Dictionary:
	for g: Dictionary in games:
		if g["id"] == id:
			return g
	return {}


## P33-24: what this peer has to do on this thing, the digs and jobs that aren't finished first: [{id, title, done}].
func on_thing(thing: String) -> Array:
	var out: Array = []
	for g: Dictionary in games:
		if not str(g["id"]).contains("/") and THING.get(g["kind"], "") == thing:
			out.append({"id": g["id"], "title": g["title"], "done": g["done"]})
	for j: Dictionary in _work().jobs:
		if thing_of(j) == thing:
			out.append({"id": j["id"], "title": j["title"], "done": j["done"]})
	return out.filter(func(t: Dictionary) -> bool: return not t["done"]) + out.filter(func(t: Dictionary) -> bool: return t["done"])


## Which thing a dig or a job is done on, or "" for the computer (and for the exam table in the lab).
static func thing_of(task: Dictionary) -> String:
	return THING.get(JOB_KIND.get(task.get("kind", ""), KIND_OF.get(task.get("action", ""), "")), "")


## The same in words: "on the TV", or "".
static func where_of(task: Dictionary) -> String:
	return WHERE.get(thing_of(task), "")


# --- host: lifecycle -----------------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	_games = {}
	views_sent = []
	facts = CaseLibrary.facts(case_data)
	_seed = "%s/%d" % [case_data["id"], int(case_data["variant"]["seed"])]
	facts["gossip"] = JudgeGame.gossip(_rng("gossip"))
	_spoiled = {}
	var kinds: Array = []
	for g: Dictionary in case_data["digs"]:
		if KIND_OF.has(g["action"]):
			var kind: String = "test" if g["action"] == "labtest" and g["id"] in SECOND_LAB else KIND_OF[g["action"]]
			if not kind in kinds:
				kinds.append(kind)
			_games[g["id"]] = {"kind": kind, "role": g["role"], "tool": g["tool"], "title": g["title"], "try": 0, "lock_ms": 0, "last": "", "done": false}
	for j: Dictionary in case_data.get("jobs", []):
		for i: int in (j["steps"] as Array).size():
			var s: Dictionary = j["steps"][i]
			if STEP_KIND.has(s["type"]):
				var kind: String = STEP_KIND[s["type"]]
				if not kind in kinds:
					kinds.append(kind)
				_games["%s/%d" % [j["id"], i]] = {"kind": kind, "role": j["role"], "tool": j["tool"], "title": j["title"], "try": 0, "lock_ms": 0, "last": "", "done": false,
					"job": j["id"], "step": i, "test": str(s.get("test", "")), "at": (s.get("options", []) as Array).map(func(o: Dictionary) -> Array: return o.get("at", []))}
	if case_data.has("interrogation") and "interrogation" in case_data.get("rooms", []):
		kinds.append("nerves")  # Interrogation asks for a deal every round (host_nerves)
	host_deal(levels_for(kinds, int(case_data["difficulty"]), _rng("levels")))
	_c_strikes.rpc(0, "")


## P33: every kind plays at the drawer's level, and in some drawers one of them is a step harder.
static func levels_for(kinds: Array, difficulty: int, rng: RandomNumberGenerator) -> Dictionary:
	var how: Array = CaseTiers.of(difficulty)["mini"]
	var out := {}
	var harder := MiniGame.mixed(rng, kinds).slice(0, int(how[1]))
	for k: String in kinds:
		out[k] = mini(int(how[0]) + (1 if k in harder else 0), MiniGame.BRUTAL)
	return out


## Write the manual for these levels and lay every mini game out.
func host_deal(levels: Dictionary) -> void:
	_levels = levels
	_pages = {}
	for k: String in levels:
		var game := MiniGame.of(k)
		for g: Dictionary in _games.values():
			if g["kind"] == k and str(g.get("test", "")) != "" and not g["test"] in game.needs:
				game.needs.append(g["test"])
		_pages[k] = game.pages(levels[k], _rng("pages/" + k))
	for id: String in _games:
		_lay_out(id)
	_c_clear.rpc()
	for p: int in _inv()._holders(Roles.LEAD):
		_send_manual(p)
	for id: String in _games:
		_push(id)
	for p: int in _director().roles:
		_send_gossip(p)


func _send_gossip(peer: int) -> void:
	var out := {}
	for r: String in facts["gossip"]:
		if _pages.has("judge") and peer in _inv()._holders(r):
			out[r] = facts["gossip"][r]
	if not out.is_empty():
		views_sent.append({"peer": peer, "what": "gossip", "role": out.keys()[0], "data": out})
		_c_gossip.rpc_id(peer, out)


## The same case, seed, mini game and try always come out the same, so a saved case only needs the number of tries.
func _rng(what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ("%s/%s" % [_seed, what]).hash()
	return r


func _lay_out(id: String) -> void:
	var g: Dictionary = _games[id]
	var game := MiniGame.of(g["kind"])
	game.want_page = str(g.get("test", ""))
	game.places = g.get("at", [])
	g["half"] = game.deal(_levels[g["kind"]], _rng("%s/%d" % [id, g["try"]]), _pages[g["kind"]], facts)


func host_end() -> void:
	_games = {}
	_pages = {}
	_spoiled = {}
	_c_clear.rpc()
	_c_strikes.rpc(0, "")


# --- host: answers -------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_answer(id: String, attempt: int, index: int) -> void:
	if multiplayer.is_server() and _inv()._open():
		host_answer(_sender(), id, attempt, index)


## `attempt` says which layout they were looking at: a teammate's wrong answer may just have changed it.
func host_answer(peer: int, id: String, attempt: int, index: int) -> bool:
	var g: Dictionary = _games.get(id, {})
	if not _active() or g.is_empty() or not (peer in _inv()._holders(g["role"])) or not is_on(id) or not _in_place(peer, g):
		return false
	var game := MiniGame.of(g["kind"])
	var half: Dictionary = g["half"]
	if g["done"] or attempt != int(g["try"]) or Time.get_ticks_msec() < int(g["lock_ms"]) or index < 0 or index >= game.count(half["seen"]):
		return false
	Activity.note(self, peer, "dig")
	if index == int(half["answer"]):
		g["done"] = true
		g["last"] = game.praise()
		if g.has("job"):
			var seen: Dictionary = half["seen"]
			_work().host_game_won(g["job"], g["step"], seen["at"][index] if seen.has("at") else [], index, int(g["try"]))
		else:
			_inv().host_game_over(id, true)
		_push(id)
		return true
	g["last"] = "Not that one. Look again."
	if index == int(half["trap"]) and not g.has("job") and _inv().host_game_over(id, false):  # P24-04: a real result that proves nothing
		g["done"] = true
		g["last"] = "INCONCLUSIVE. That one was smudged."
	else:
		g["try"] = int(g["try"]) + 1
		g["lock_ms"] = Time.get_ticks_msec() + int(WRONG_LOCK_S * game.patience(_levels[g["kind"]]) * _director().wait_scale() * Assist.factor(self, "lab" if g["kind"] == "uv" else "station:" + str(g["role"])) * 1000)
		_lay_out(id)
	host_strike("%s %s." % [Net.display_name(peer), game.blunder()])
	_push(id)
	return false


## P33-14: how nervous the suspect in the chair gets about each question of this round. The case says which one hurts.
func host_nerves(round_n: int, sore: int) -> Dictionary:
	var game := MiniGame.of("nerves")
	game.want_page = MiniGame.pick(_rng("nerves/drink"), _pages["nerves"])["which"][0]
	var half := game.deal(_levels["nerves"], _rng("nerves/%d" % round_n), _pages["nerves"], facts)
	var signs: Array = half["seen"]["signs"]
	var was := int(half["answer"]) / 3
	var hurts: Array = signs[was]
	signs[was] = signs[sore]
	signs[sore] = hurts
	return {"level": _levels["nerves"], "drink": half["seen"]["page"], "signs": signs, "way": int(half["answer"]) % 3}


## P33-04: a mistake the whole team feels. After three the clock is as fast as it gets.
func host_strike(why: String) -> void:
	strikes = mini(strikes + 1, MAX_STRIKES)
	_c_strikes.rpc(strikes, why)
	_director().host_set_rate(CLOCK_RATE[strikes])


# --- host: P33-15, Rescue the manual ----------------------------------------------------------

## Something happens to a page the team still needs: coffee on it (easy), the page falls out in pieces (tricky), or half
## of it walks off on a teammate's shoe (brutal). `way` is for tests.
func host_spoil(way: int = -1) -> bool:
	var open := _games.keys().filter(func(id: String) -> bool: return is_on(id) and not _games[id]["done"])
	if not _active() or not _spoiled.is_empty() or open.is_empty():
		return false
	var kind: String = _games[open[randi_range(0, open.size() - 1)]]["kind"]
	var helpers := _director().roles.keys().filter(func(p: int) -> bool: return Net.players.has(p) and not p in _inv()._holders(Roles.LEAD) and not _director().is_ghost(p))
	way = int(_levels[kind]) if way < 0 else way
	if way == 2 and helpers.is_empty():
		way = 1
	_spoiled = {"kind": kind, "way": way, "helper": helpers[randi_range(0, helpers.size() - 1)] if way == 2 else 0}
	_told_shoe = 0
	_send_spoiled()
	return true


func _send_spoiled() -> void:
	for p: int in _inv()._holders(Roles.LEAD):
		_c_spoiled.rpc_id(p, {} if _spoiled.is_empty() else {"kind": _spoiled["kind"], "way": _spoiled["way"]})


## The Lead wiped it clean or put the pieces in order. A torn page needs its other half.
@rpc("any_peer", "call_local", "reliable")
func request_mended() -> void:
	if _active() and _sender() in _inv()._holders(Roles.LEAD) and not _spoiled.is_empty() and int(_spoiled["way"]) < 2:
		_mended(_sender())


func _mended(peer: int) -> void:
	var helper := int(_spoiled["helper"])
	_spoiled = {}
	_send_spoiled()
	if Net.players.has(helper):
		_c_scrap.rpc_id(helper, false)
	Activity.note(self, peer, "assist" if peer == helper else "manual")
	(get_parent().get_node("Distractions") as Distractions).host_closed("manual")


func _process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not _active() or int(_spoiled.get("way", 0)) != 2:
		return
	_near_s -= delta
	if _near_s > 0.0:
		return
	_near_s = 0.25
	var helper := int(_spoiled["helper"])
	var a := Player.find(get_tree(), helper)
	if a == null or not Net.players.has(helper) or _director().is_ghost(helper):  # they left, and the scrap came off at the door
		_spoiled["way"] = 1
		_send_spoiled()
		return
	if _told_shoe != helper:
		_told_shoe = helper
		_c_scrap.rpc_id(helper, true)
	for p: int in _inv()._holders(Roles.LEAD):
		var b := Player.find(get_tree(), p)
		if b and a.global_position.distance_to(b.global_position) < SCRAP_RANGE:
			_told_shoe = 0
			_mended(helper)
			return


# --- host: who may see what ----------------------------------------------------------------

func _view(id: String) -> Dictionary:
	var g: Dictionary = _games[id]
	return {"id": id, "kind": g["kind"], "role": g["role"], "tool": g["tool"], "title": g["title"], "level": _levels[g["kind"]], "try": g["try"],
		"seen": {} if g["done"] else (g["half"]["seen"] as Dictionary).duplicate(true), "done": g["done"], "last": g["last"],
		"lock_s": maxf(0.0, (int(g["lock_ms"]) - Time.get_ticks_msec()) / 1000.0)}


## Can somebody work on this one now?
func is_on(id: String) -> bool:
	var g: Dictionary = _games[id]
	return _work().host_on_step(g["job"], g["step"]) if g.has("job") else _inv().dig_open(id)


func _in_place(peer: int, g: Dictionary) -> bool:
	if g.has("job"):
		return _work().host_in_place(peer, g["job"])
	return THING.has(g["kind"]) or _inv()._station_ok(g["role"])  # a crashed computer doesn't stop the TV


func _push(id: String) -> void:
	if is_on(id) or _games[id]["done"]:
		for p: int in _inv()._holders(_games[id]["role"]):
			_send(p, id)
		for p: int in _director().roles:
			_send_notes(p, id)


## P33-16: the Lead's own games are about things only the team knows. Each of them gets what their own roles know.
func _send_notes(peer: int, id: String) -> void:
	var g: Dictionary = _games[id]
	var all: Dictionary = g["half"].get("notes", {})
	var sheets: Array = []
	var role := ""
	for r: String in all:
		if peer in _inv()._holders(r):
			role = r
			sheets.append_array((all[r] as Array).map(func(s: Dictionary) -> Dictionary: return s.merged({"role": r})))
	if not sheets.is_empty():
		var v := {} if g["done"] else {"kind": g["kind"], "sheets": sheets}
		views_sent.append({"peer": peer, "what": "notes", "role": role, "data": v})
		_c_notes.rpc_id(peer, id, v)


func _send(peer: int, id: String) -> void:
	var v := _view(id)
	views_sent.append({"peer": peer, "what": "game", "role": _games[id]["role"], "data": v})
	_c_game.rpc_id(peer, v)


func _send_manual(peer: int) -> void:
	var out: Array = []
	for k: String in _pages:
		var role: String = Roles.FIELD if k == "nerves" else _games.values().filter(func(g: Dictionary) -> bool: return g["kind"] == k)[0]["role"]
		out.append({"kind": k, "role": role, "title": MiniGame.of(k).title(), "pages": (_pages[k] as Array).duplicate(true)})
	views_sent.append({"peer": peer, "what": "manual", "role": Roles.LEAD, "data": out})
	_c_manual.rpc_id(peer, out)


## A dig that wasn't open yet just opened, or a job got to this step.
func host_opened(id: String) -> void:
	if _active() and _games.has(id):
		_push(id)


# --- P16: rejoin, handover, resume ----------------------------------------------------------

func host_sync_to(peer: int) -> void:
	_c_clear.rpc_id(peer)
	if not _active():
		return
	_c_strikes.rpc_id(peer, strikes, "")
	_send_gossip(peer)
	if peer in _inv()._holders(Roles.LEAD):
		_send_manual(peer)
		_send_spoiled()
	for id: String in _games:
		if (is_on(id) or _games[id]["done"]) and peer in _inv()._holders(_games[id]["role"]):
			_send(peer, id)
		if is_on(id):
			_send_notes(peer, id)


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	var out := {}
	for id: String in _games:
		out[id] = {"try": _games[id]["try"], "done": _games[id]["done"], "last": _games[id]["last"]}
	return {"games": out, "strikes": strikes}


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	for id: String in s.get("games", {}):
		if _games.has(id):
			(_games[id] as Dictionary).merge({"try": int(s["games"][id]["try"]), "done": bool(s["games"][id]["done"]), "last": str(s["games"][id]["last"])}, true)
			_lay_out(id)
	for id: String in _games:
		_push(id)
	var n := clampi(int(s.get("strikes", 0)), 0, MAX_STRIKES)
	if n > 0:
		_c_strikes.rpc(n, "")
		_director().host_set_rate(CLOCK_RATE[n])


# --- host -> clients -------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_clear() -> void:
	games = []
	manual = []
	gossip = {}
	notes = {}
	spoiled = {}
	scrap = false
	spoiled_changed.emit()
	MiniView.forget()
	games_changed.emit("")
	manual_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_game(v: Dictionary) -> void:
	v["lock_until_ms"] = Time.get_ticks_msec() + int(float(v["lock_s"]) * 1000)
	for i: int in games.size():
		if games[i]["id"] == v["id"]:
			games[i] = v
			games_changed.emit(str(v["id"]))
			return
	games.append(v)
	games_changed.emit(str(v["id"]))


@rpc("authority", "call_local", "reliable")
func _c_gossip(knows: Dictionary) -> void:
	gossip = knows


@rpc("authority", "call_local", "reliable")
func _c_notes(id: String, v: Dictionary) -> void:
	var was: Dictionary = notes.get(id, {})
	notes.erase(id)
	if v.is_empty():
		return
	notes[id] = v
	if str(v["kind"]) == "lie" and was.is_empty() or not was.is_empty() and str(was) != str(v):
		_director().toast.emit("New in your case file [G]: %s." % ("a statement for the Lead" if str(v["kind"]) == "lie" else "you remember it differently now"))


@rpc("authority", "call_local", "reliable")
func _c_spoiled(v: Dictionary) -> void:
	var was := spoiled
	spoiled = v
	spoiled_changed.emit()
	if not v.is_empty() and v != was:
		_director().toast.emit("%s  Page: %s. Press [T]." % [["COFFEE ON THE MANUAL!", "THE MANUAL FELL APART!", "THE MANUAL IS TORN!"][int(v["way"])], MiniGame.of(v["kind"]).title()])
		Sfx.play_ui(get_tree(), "splash" if int(v["way"]) == 0 else "paper")


@rpc("authority", "call_local", "reliable")
func _c_scrap(on: bool) -> void:
	scrap = on
	spoiled_changed.emit()
	_director().toast.emit("There's half a page of the manual stuck to your shoe. Take it to the Lead!" if on else "You gave the Lead their half page back.")


@rpc("authority", "call_local", "reliable")
func _c_manual(chapters: Array) -> void:
	manual = chapters
	manual_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_strikes(n: int, why: String) -> void:
	strikes = n
	strikes_changed.emit()
	if why != "":
		_director().toast.emit("STRIKE %s  %s The clock runs faster." % ["✗".repeat(n), why])
		Sfx.play_ui(get_tree(), "failed")
