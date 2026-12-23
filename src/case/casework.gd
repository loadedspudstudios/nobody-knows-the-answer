class_name Casework
extends Node
## Phase 25: the longer jobs that only two departments can do. Forensics takes a sealed bag from the lab tray through the
## UV lamp, the camera and the print database (P25-01..03) and compares lab samples (P25-04). Intel traces money
## (P25-05), pulls a still off a security tape (P25-06) and searches the other databases (P25-07).
##
## A job is a short row of steps from the case file (`jobs`, see docs/CASES_README.md). Every step is one thing to do
## with at most 3 choices; the last one earns the job's item, which then goes through packing and the board as usual.
##
## Host-authoritative and private: a player only ever gets the step they are on, without its answer, its replies or
## what the job leads to, and only for roles they hold. The host judges everything, the camera shot included.

signal jobs_changed(id: String)
signal exam_opened(id: String)

const KINDS: Array[String] = ["exam", "compare", "finance", "cctv", "search"]
const WRONG_LOCK_S: float = 10.0
const RETAKE_S: float = 2.0
const CLEAN_SHOT: float = 0.24  # how far off centre a photo may be, as a share of half the picture's height
const TESTS: Dictionary = {
	"print": "Fingerprints", "casing": "Ballistics", "shoe": "Footwear", "fabric": "Fabric", "hair": "Hair", "toolmark": "Toolmarks",
	"blood": "Blood", "dna": "DNA",
}

# --- this peer's jobs (never anybody else's) ---
var jobs: Array = []  # views, see _view(); "lock_until_ms" is added on arrival

# --- host only ---
var views_sent: Array = []  # [{peer, role, view}] (autotest privacy check)
var _jobs: Dictionary = {}  # id -> job, straight from the case file
var _st: Dictionary = {}  # id -> {step, lock_ms, used, trail, last, good, done, shot, blurry}


static func of(n: Node) -> Casework:
	return n.get_tree().current_scene.get_node_or_null("Casework") as Casework


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _jobs.is_empty()


func _room() -> SideRoom:
	for r: Node in get_tree().get_nodes_in_group("side_rooms"):
		if (r as SideRoom).id == "forensics":
			return r as SideRoom
	return null


## This peer's own copy of a job ({} if it isn't theirs).
func mine(id: String) -> Dictionary:
	for j: Dictionary in jobs:
		if j["id"] == id:
			return j
	return {}


func my_exam() -> Dictionary:
	for j: Dictionary in jobs:
		if j["kind"] == "exam":
			return j
	return {}


# --- host: lifecycle -----------------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	_jobs = {}
	_st = {}
	views_sent = []
	for j: Dictionary in case_data.get("jobs", []):
		_jobs[j["id"]] = j
		_st[j["id"]] = {"step": 0, "lock_ms": 0, "used": [], "trail": [], "last": "", "good": true, "done": false, "shot": 0.0, "blurry": false}
		if j["kind"] == "cctv":
			_give_frame(j, case_data)
	_c_clear.rpc()
	for id: String in _jobs:
		_push(id)


## The still carries its own picture: the page and the board piece draw the frame that was captured.
func _give_frame(j: Dictionary, case_data: Dictionary) -> void:
	for e: Dictionary in case_data["evidence"]:
		if e["id"] == j["unlocks"]:
			for s: Dictionary in j["steps"]:
				if s["type"] == "still":
					var t := _tape(s, case_data)
					(e["pin"] as Dictionary)["frame"] = {"feed": t["feed"], "cast": t["cast"], "at": Cctv.minutes(e["timestamp"])}


func host_end() -> void:
	_jobs = {}
	_st = {}
	_c_clear.rpc()


func host_state(id: String) -> Dictionary:
	return _st.get(id, {})


## Jobs these roles still have to do. `untouched`: only the ones nobody has started.
func host_open_jobs(held: Array, untouched: bool = false) -> Array:
	return _jobs.values().filter(func(j: Dictionary) -> bool:
		var st: Dictionary = _st[j["id"]]
		return j["role"] in held and not st["done"] and (not untouched or (int(st["step"]) == 0 and (st["used"] as Array).is_empty())))


# --- host: doing the work ------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_step(id: String, step: int, payload: Variant) -> void:
	if multiplayer.is_server() and _inv()._open():
		host_step(_sender(), id, step, payload)


## One move. `payload` is the choice (0-2), how far off centre the photo was, or the minute on the tape.
func host_step(peer: int, id: String, step: int, payload: Variant) -> void:
	var j: Dictionary = _jobs.get(id, {})
	if not _active() or j.is_empty() or not (peer in _inv()._holders(j["role"])) or not (payload is int or payload is float):
		return
	var st: Dictionary = _st[id]
	if st["done"] or int(st["step"]) != step or Time.get_ticks_msec() < int(st["lock_ms"]) or not _in_place(peer, j):
		return
	var s: Dictionary = j["steps"][step]
	match str(s["type"]):
		"photo":
			_photo(peer, j, st, float(payload))
		"still":
			_still(j, st, s, float(payload))
		_:
			var i := int(payload)
			if i < 0 or i >= (s["options"] as Array).size() or i in (st["used"] as Array):
				return
			var o: Dictionary = s["options"][i]
			if i == int(s["answer"]):
				st["trail"].append(str(o["label"]))
				_advance(j, st, str(o["reply"]))
			else:
				st["used"].append(i)
				_wrong(j, st, str(o["reply"]), WRONG_LOCK_S)
	Activity.note(self, peer, "room" if j["kind"] == "exam" else "dig")
	_push(id)


## The exam happens in the lab. Everything else is done at the department's own computer.
func _in_place(peer: int, j: Dictionary) -> bool:
	if j["kind"] != "exam":
		return _inv()._station_ok(j["role"])
	var p := Player.find(get_tree(), peer)
	var room := _room()
	return p != null and room != null and room.contains_point(p.global_position)


func _wrong(j: Dictionary, st: Dictionary, reply: String, seconds: float) -> void:
	var task := "lab" if j["kind"] == "exam" else "station:" + str(j["role"])
	st["lock_ms"] = Time.get_ticks_msec() + int(seconds * _director().lab_scale() * Assist.factor(self, task) * 1000)
	st["last"] = reply
	st["good"] = false


func _advance(j: Dictionary, st: Dictionary, reply: String) -> void:
	st["step"] = int(st["step"]) + 1
	st["used"] = []
	st["last"] = reply
	st["good"] = true
	if int(st["step"]) >= (j["steps"] as Array).size():
		st["done"] = true
		_inv().host_job_done(j)


## P25-02: a centred shot is clean. Anything else is a picture of a thumb-shaped cloud: it proves nothing, the first one
## prints (free) so everybody can enjoy it, and you take another.
func _photo(peer: int, j: Dictionary, st: Dictionary, off: float) -> void:
	if off >= 0.0 and off <= CLEAN_SHOT:
		_advance(j, st, "Sharp. Straight into the database.")
		return
	_wrong(j, st, "INCONCLUSIVE. That's mostly table. Take another.", RETAKE_S)
	if not st["blurry"]:
		st["blurry"] = true
		_inv().host_blurry_photo(j, Net.display_name(peer))


## P25-06: the frame has to have the person in it.
func _still(j: Dictionary, st: Dictionary, s: Dictionary, at: float) -> void:
	if at >= Cctv.minutes(s["moment"][0]) - 0.5 and at <= Cctv.minutes(s["moment"][1]) + 0.5:
		st["shot"] = at
		st["trail"].append(Cctv.clock(at))
		_advance(j, st, "Got them. Now who is it?")
	else:
		_wrong(j, st, str(s["miss"]), RETAKE_S)


# --- host: the lab tray --------------------------------------------------------------------

func host_exam_id() -> String:
	for id: String in _jobs:
		if _jobs[id]["kind"] == "exam":
			return id
	return ""


func host_open_exam(peer: int) -> void:
	var id := host_exam_id()
	if _active() and id != "" and peer in _inv()._holders(_jobs[id]["role"]) and _in_place(peer, _jobs[id]):
		_c_open.rpc_id(peer, id)


# --- host: what a player may see -----------------------------------------------------------

func _view(j: Dictionary) -> Dictionary:
	var st: Dictionary = _st[j["id"]]
	var v := {
		"id": j["id"], "kind": j["kind"], "role": j["role"], "tool": j["tool"], "title": j["title"], "model": j.get("model", ""),
		"step": st["step"], "steps": (j["steps"] as Array).size(), "done": st["done"], "trail": (st["trail"] as Array).duplicate(),
		"last": st["last"], "good": st["good"], "lock_s": maxf(0.0, (int(st["lock_ms"]) - Time.get_ticks_msec()) / 1000.0), "now": {},
	}
	if st["done"]:
		v["eid"] = j["unlocks"]
		return v
	v["now"] = _sanitize(j, st)
	return v


func _sanitize(j: Dictionary, st: Dictionary) -> Dictionary:
	var s: Dictionary = j["steps"][int(st["step"])]
	var out := {"type": s["type"], "prompt": s.get("prompt", ""), "used": (st["used"] as Array).duplicate()}
	if s.has("options"):
		out["options"] = (s["options"] as Array).map(func(o: Dictionary) -> Dictionary:
			var po := {"label": o["label"]}
			for k: String in ["sub", "icon", "at", "look"]:
				if o.has(k):
					po[k] = o[k]
			return po)
	match str(s["type"]):
		"compare":
			out["test"] = s["test"]
			out["sample"] = s["options"][int(s["answer"])]["look"]  # what is under the lens; finding its twin is the job
		"photo":
			out["at"] = _found_at(j)
		"still":
			out.merge(_tape(s, _director()._current))
		"who":
			for x: Dictionary in j["steps"]:
				if x["type"] == "still":
					out.merge(_tape(x, _director()._current))
			out["shot"] = st["shot"]
	return out


## Where on the item the print was found.
func _found_at(j: Dictionary) -> Array:
	for s: Dictionary in j["steps"]:
		if s["type"] == "uv":
			return s["options"][int(s["answer"])]["at"]
	return [0, 0, 0]


## The tape, with everybody on it renamed: a suspect's id in the data would name them.
func _tape(s: Dictionary, case_data: Dictionary) -> Dictionary:
	var cast: Dictionary = case_data["cctv"]["cast"]
	var alias := {}
	var out_cast := {}
	var tracks: Array = []
	for t: Dictionary in s["feed"]["tracks"]:
		if not alias.has(t["who"]):
			alias[t["who"]] = "p%d" % alias.size()
			out_cast[alias[t["who"]]] = (cast[t["who"]] as Dictionary).duplicate()
		if t.has("look"):  # dressed differently on this tape: a lanyard that has gone missing
			out_cast[alias[t["who"]]]["look"] = t["look"]
		var c := t.duplicate(true)
		c["who"] = alias[t["who"]]
		tracks.append(c)
	return {"feed": {"cam": s["feed"]["cam"], "place": s["feed"]["place"], "scene": s["feed"]["scene"], "tracks": tracks}, "cast": out_cast, "window": s["window"]}


func _push(id: String) -> void:
	for peer: int in _inv()._holders(_jobs[id]["role"]):
		_send(peer, id)


func _send(peer: int, id: String) -> void:
	var v := _view(_jobs[id])
	views_sent.append({"peer": peer, "role": _jobs[id]["role"], "view": v})
	_c_job.rpc_id(peer, v)


# --- P16: rejoin, handover, resume ----------------------------------------------------------

func host_sync_to(peer: int) -> void:
	_c_clear.rpc_id(peer)
	if not _active():
		return
	for id: String in _jobs:
		if peer in _inv()._holders(_jobs[id]["role"]):
			_send(peer, id)


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	var out := _st.duplicate(true)
	for id: String in out:
		out[id]["lock_ms"] = maxi(0, int(out[id]["lock_ms"]) - Time.get_ticks_msec())
	return {"jobs": out}


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	for id: String in s.get("jobs", {}):
		if not _st.has(id):
			continue
		var was: Dictionary = s["jobs"][id]
		was["lock_ms"] = Time.get_ticks_msec() + int(was["lock_ms"])
		was["used"] = (was["used"] as Array).map(func(i: float) -> int: return int(i))
		_st[id] = was
		_push(id)


# --- host -> clients -------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_clear() -> void:
	jobs = []
	jobs_changed.emit("")


@rpc("authority", "call_local", "reliable")
func _c_job(v: Dictionary) -> void:
	v["lock_until_ms"] = Time.get_ticks_msec() + int(float(v["lock_s"]) * 1000)
	for i: int in jobs.size():
		if jobs[i]["id"] == v["id"]:
			jobs[i] = v
			jobs_changed.emit(str(v["id"]))
			return
	jobs.append(v)
	jobs_changed.emit(str(v["id"]))


@rpc("authority", "call_local", "reliable")
func _c_open(id: String) -> void:
	exam_opened.emit(id)
