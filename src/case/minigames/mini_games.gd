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

const KIND_OF: Dictionary = {"lift": "lift", "crossref": "fake", "faces": "faces", "labtest": "mix", "phone": "wave", "travel": "route"}  # dig action -> mini game
const SECOND_LAB: Array[String] = ["D17", "D18"]  # the labtest a teammate asks for: Run the right test
const STEP_KIND: Dictionary = {"compare": "match", "uv": "uv", "ripped": "ripped", "money": "money", "camera": "camera", "record": "record", "message": "message", "phone": "witness", "tape": "tapes", "fits": "fits"}  # job step -> mini game
const WRONG_LOCK_S: float = 8.0
const MAX_STRIKES: int = 3
const CLOCK_RATE: Array[float] = [1.0, 1.1, 1.2, 1.3]  # how fast the case clock runs after each strike

# --- this peer (never anybody else's half) ---
var games: Array = []  # views, see _view()
var manual: Array = []  # chapters: [{kind, role, title, pages}]
# --- everybody ---
var strikes: int = 0

# --- host only ---
var views_sent: Array = []  # [{peer, what, data}] (autotest privacy check)
var facts: Dictionary = {}
var _games: Dictionary = {}  # dig id -> {kind, role, tool, title, level, try, lock_ms, last, done, half}
var _pages: Dictionary = {}  # kind -> pages
var _levels: Dictionary = {}  # kind -> level
var _seed: String = ""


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


# --- host: lifecycle -----------------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	_games = {}
	views_sent = []
	facts = CaseLibrary.facts(case_data)
	_seed = "%s/%d" % [case_data["id"], int(case_data["variant"]["seed"])]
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
		g["lock_ms"] = Time.get_ticks_msec() + int(WRONG_LOCK_S * _director().wait_scale() * Assist.factor(self, "lab" if g["kind"] == "uv" else "station:" + str(g["role"])) * 1000)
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
	return _work().host_in_place(peer, g["job"]) if g.has("job") else _inv()._station_ok(g["role"])


func _push(id: String) -> void:
	if is_on(id) or _games[id]["done"]:
		for p: int in _inv()._holders(_games[id]["role"]):
			_send(p, id)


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
	if peer in _inv()._holders(Roles.LEAD):
		_send_manual(peer)
	for id: String in _games:
		if (is_on(id) or _games[id]["done"]) and peer in _inv()._holders(_games[id]["role"]):
			_send(peer, id)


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
