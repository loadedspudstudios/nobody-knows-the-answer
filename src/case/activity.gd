class_name Activity
extends Node
## Phase 14 (P14-01): host-side activity telemetry. Counts each player's meaningful actions (dig, print, pin,
## string, mark, room action, request answered, assist) and measures how much of the case timer they were busy.
##
## A player counts as busy while they did something meaningful in the last IDLE_S seconds, or while they are inside
## a dig, a station, a room screen or the board (clients report what they have open; telemetry only, no gameplay
## depends on it). Idle stretches over IDLE_S are logged. At the end of a case the host prints a summary and appends
## one JSON line per case to user://playtest_log.jsonl (feeds P7-03).
##
## Host only. Nothing here is sent to clients, and nothing here reads case data.

signal idle_tick(peer: int, idle_s: float)  # once per second per role holder with nothing open (Leads listens)

const IDLE_S: float = 45.0  # a gap this long is an idle stretch
const GAP_LIMIT_S: float = 90.0  # exit test: nobody idle longer than this
const BUSY_TARGET: float = 0.8  # exit test: busy 80%+ of the timer
const TICK_S: float = 1.0
const LOG_PATH: String = "user://playtest_log.jsonl"
const FOCUS_KINDS: Array[String] = ["station", "board", "room", "assist"]

var last_report: Dictionary = {}  # the last finished case (autotest reads it)
var _running: bool = false
var _case_id: String = ""
var _party: int = 0
var _start_ms: int = 0
var _tick_ms: int = 0
var _p: Dictionary = {}  # peer -> {roles, name, last_ms, busy_ms, idle_from_ms, gaps: [s], actions: {kind: n}, focus: {kind: true}, longest_s}


func _director() -> Director:
	return get_parent().get_node("Director") as Director


static func of(n: Node) -> Activity:
	## Any node in the office can reach the telemetry this way (null outside the office).
	var o := n.get_tree().get_first_node_in_group("office") if n.is_inside_tree() else null
	return o.get_node_or_null("Activity") as Activity if o else null


static func note(n: Node, peer: int, kind: String) -> void:
	## Shorthand for the hooks in Investigation, the board, the rooms, leads and assists.
	var a := of(n)
	if a and n.multiplayer.is_server():
		a.host_action(peer, kind)


static func tally(n: Node, peer: int, kind: String) -> void:
	## P21-03: something that only counts towards a title. It is not work, so it never makes anyone look busy.
	var a := of(n)
	if a and n.multiplayer.is_server():
		a.host_tally(peer, kind)


static func report(n: Node, kind: String, on: bool) -> void:
	## Client side: tell the host this player opened or closed a screen (telemetry only).
	var a := of(n)
	if a and n.multiplayer.has_multiplayer_peer() and Session.state == Session.State.INVESTIGATION:
		a.report_focus.rpc_id(1, kind, on)


func scale() -> float:
	## --fast autotests squash the 45 s idle threshold the same way they squash the lab timers.
	var d := _director()
	return d.lab_scale() if d else 1.0


func idle_s() -> float:
	return IDLE_S * scale()


# --- host lifecycle ---------------------------------------------------------------------

func host_begin(case_data: Dictionary, roles: Dictionary) -> void:
	_running = true
	_case_id = str(case_data.get("id", ""))
	_start_ms = Time.get_ticks_msec()
	_tick_ms = _start_ms
	_p = {}
	var holders := 0
	for peer: int in roles:
		if (roles[peer] as Array).is_empty():
			continue
		holders += 1
		_p[peer] = {
			"roles": (roles[peer] as Array).duplicate(), "name": Net.display_name(peer), "last_ms": _start_ms,
			"busy_ms": 0, "idle_from_ms": -1, "gaps": [], "actions": {}, "focus": {}, "longest_s": 0.0,
		}
	_party = holders


func host_end(solved: bool) -> Dictionary:
	if not _running:
		return {}
	_running = false
	var now := Time.get_ticks_msec()
	_tick(now)
	var total_s := maxf(0.001, (now - _start_ms) / 1000.0)
	var players: Array = []
	var by_role: Dictionary = {}
	var inv := get_parent().get_node("Investigation") as Investigation
	for peer: int in _p:
		var st: Dictionary = _p[peer]
		_close_gap(st, now)
		var busy := clampf(float(st["busy_ms"]) / 1000.0 / total_s, 0.0, 1.0)
		players.append({
			"name": st["name"], "roles": st["roles"], "busy_pct": snappedf(busy * 100.0, 0.1),
			"longest_gap_s": snappedf(float(st["longest_s"]) / scale(), 0.1), "idle_stretches": (st["gaps"] as Array).size(),
			"actions": st["actions"], "tasks": inv.host_tasks(st["roles"]),  # P33-21: [done, dealt]
		})
		for r: String in ([] if st.get("left", false) else st["roles"]):
			by_role[r] = snappedf(busy * 100.0, 0.1)
	last_report = {
		"case": _case_id, "party_size": _party, "solved": solved, "seconds": snappedf(total_s / scale(), 0.1),
		"busy_pct_by_role": by_role, "players": players, "scale": scale(), "strikes": MiniGames.of(self).strikes,
		"proof": inv.host_proof(), "culprit": str(inv._case.get("ending", "")),  # P34-13
		"time": Time.get_datetime_string_from_system(true),
	}
	last_report["exit_test"] = exit_test(last_report)
	_write(last_report)
	print("[activity] %s" % summary(last_report))
	return last_report


static func exit_test(r: Dictionary) -> bool:
	## Phase 14 exit test for one case: everyone busy 80%+ and nobody idle longer than 90 s.
	for pl: Dictionary in r.get("players", []):
		if float(pl["busy_pct"]) < BUSY_TARGET * 100.0 or float(pl["longest_gap_s"]) > GAP_LIMIT_S:
			return false
	return not (r.get("players", []) as Array).is_empty()


static func summary(r: Dictionary) -> String:
	var parts: Array = []
	for pl: Dictionary in r.get("players", []):
		parts.append("%s (%s) busy %.0f%%, longest gap %.0fs, %d actions, %d of %d tasks" % [
			pl["name"], "+".join(pl["roles"]), float(pl["busy_pct"]), float(pl["longest_gap_s"]), _sum(pl["actions"]), int(pl["tasks"][0]), int(pl["tasks"][1])])
	return "%s, %d players: %s. Exit test %s" % [r.get("case", "?"), int(r.get("party_size", 0)), "; ".join(parts), "PASS" if r.get("exit_test", false) else "not met"]


static func _sum(d: Dictionary) -> int:
	var n := 0
	for k: String in d:
		n += int(d[k])
	return n


func _write(r: Dictionary) -> void:
	if OS.get_cmdline_user_args().has("--autotest"):
		return  # keep test runs out of the real playtest log
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE if FileAccess.file_exists(LOG_PATH) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(r))


# --- host: events ----------------------------------------------------------------------------

func host_action(peer: int, kind: String) -> void:
	if not _running or not _p.has(peer):
		return
	var st: Dictionary = _p[peer]
	var now := Time.get_ticks_msec()
	_close_gap(st, now)
	st["last_ms"] = now
	st["actions"][kind] = int(st["actions"].get(kind, 0)) + 1


func host_tally(peer: int, kind: String) -> void:
	if _running and _p.has(peer):
		var t: Dictionary = _p[peer].get_or_add("tally", {})
		t[kind] = int(t.get(kind, 0)) + 1


## P21-03: peer -> {what: how often}, everything a title can count. Still there after the case has ended.
func counts() -> Dictionary:
	var out := {}
	for peer: int in _p:
		if _p[peer].get("left", false):
			continue
		var c: Dictionary = (_p[peer]["actions"] as Dictionary).duplicate()
		c["work"] = _sum(c)
		c.merge(_p[peer].get("tally", {}))
		c["helped"] = int(c.get("assist", 0)) + int(c.get("answered", 0))
		out[peer] = c
	return out


func host_focus(peer: int, kind: String, on: bool) -> void:
	if not _p.has(peer) or not (kind in FOCUS_KINDS):
		return
	var focus: Dictionary = _p[peer]["focus"]
	if on:
		focus[kind] = true
	else:
		focus.erase(kind)


func has_focus(peer: int) -> bool:
	if not _p.has(peer):
		return false
	if not (_p[peer]["focus"] as Dictionary).is_empty():
		return true
	var iv := get_parent().get_node_or_null("Interrogation") as Interrogation
	return iv != null and peer in iv.host_observers()  # watching the interview through the glass


func idle_for(peer: int) -> float:
	## Seconds since this player's last meaningful action (0 while they have something open).
	if not _running or not _p.has(peer) or has_focus(peer):
		return 0.0
	return (Time.get_ticks_msec() - int(_p[peer]["last_ms"])) / 1000.0


func actions_of(peer: int) -> Dictionary:
	return _p[peer]["actions"] if _p.has(peer) else {}


func is_running() -> bool:
	return _running


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


@rpc("any_peer", "call_local", "reliable")
func report_focus(kind: String, on: bool) -> void:
	## Clients say when they open or close a station, room screen or the board close-up.
	if multiplayer.is_server():
		host_focus(_sender(), kind, on)


func _process(_delta: float) -> void:
	if not _running or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var now := Time.get_ticks_msec()
	if now - _tick_ms >= int(TICK_S * scale() * 1000):
		_tick(now)


func _tick(now: int) -> void:
	var dt := now - _tick_ms
	_tick_ms = now
	var limit := int(idle_s() * 1000)
	for peer: int in _p:
		var st: Dictionary = _p[peer]
		if not Net.players.has(peer):
			continue
		var busy := has_focus(peer) or now - int(st["last_ms"]) <= limit
		if busy:
			st["busy_ms"] = int(st["busy_ms"]) + dt
			_close_gap(st, now)
		elif int(st["idle_from_ms"]) < 0:
			st["idle_from_ms"] = int(st["last_ms"])
		if not has_focus(peer):
			idle_tick.emit(peer, (now - int(st["last_ms"])) / 1000.0)


# --- P16: drop, rejoin, handover, resume (time spent disconnected never counts as idle) -----------

func host_dropped(peer: int) -> void:
	if _p.has(peer):
		_close_gap(_p[peer], Time.get_ticks_msec())
		_p[peer]["focus"] = {}


func host_rekey(old: int, new: int) -> void:
	if not _p.has(old):
		return
	var st: Dictionary = _p[old]
	if _p.has(new):  # a handover: the teammate now works these roles too; the leaver keeps their own line in the log
		_p[new]["roles"] = (_p[new]["roles"] as Array) + (st["roles"] as Array)
		st["left"] = true
		return
	st["last_ms"] = Time.get_ticks_msec()
	st["idle_from_ms"] = -1
	st["focus"] = {}
	_p[new] = st
	_p.erase(old)


func host_snapshot(to_pid: Dictionary) -> Dictionary:
	var now := Time.get_ticks_msec()
	var out := {}
	for peer: int in _p:
		if to_pid.has(peer):
			var st: Dictionary = (_p[peer] as Dictionary).duplicate(true)
			st["focus"] = {}
			st["idle_from_ms"] = -1
			st["last_ms"] = 0
			out[to_pid[peer]] = st
	return {"ran_ms": now - _start_ms, "p": out}


func host_restore(s: Dictionary, to_peer: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	_start_ms = now - int(s["ran_ms"])
	_tick_ms = now
	for pid: String in s["p"]:
		if to_peer.has(pid):
			_p[to_peer[pid]] = s["p"][pid]
			_p[to_peer[pid]]["last_ms"] = now


func _close_gap(st: Dictionary, now: int) -> void:
	## A gap runs from the last meaningful action until the player is busy again.
	var from := int(st["idle_from_ms"])
	if from < 0:
		return
	st["idle_from_ms"] = -1
	var gap := (now - from) / 1000.0
	st["longest_s"] = maxf(float(st["longest_s"]), gap)
	if gap > idle_s():
		(st["gaps"] as Array).append(snappedf(gap / scale(), 0.1))
