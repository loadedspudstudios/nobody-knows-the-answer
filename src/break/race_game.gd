class_name RaceGame
extends BreakGame
## P18-04: office chair racing. 3 laps of the taped track for 1 to 4 chairs. Hit the start post, get into a chair,
## and go round as the arrows show. Cutting across the lounge doesn't count: the host only advances a racer who
## is inside the tape, one twelfth of the track at a time.

enum Phase { IDLE, GRID, COUNT, GO }

const LAPS: int = 3
const SECTORS: int = 12
const GRID_S: float = 8.0
const COUNT_S: float = 3.0
const MAX_S: float = 120.0
const SLACK: float = 0.35  # how far a chair's middle may stray over the tape

var phase: Phase = Phase.IDLE  # public
var chairs: Array[RaceChair] = []
var banner_label: Label3D
var racers: Dictionary = {}  # host: peer -> {sector, laps, lap_ms, best, done}
var _until_ms: int = 0
var _go_ms: int = 0
var _beep: int = 0
var _finished: int = 0


func id() -> String:
	return "race"


func verb_ing() -> String:
	return "racing"


func prompt(_key: String, _player: Player) -> String:
	return "[E] Start a chair race (%d laps)" % LAPS if phase == Phase.IDLE else "A race is on"


func host_use(_key: String, player: Player) -> void:
	if phase != Phase.IDLE:
		return
	for c: RaceChair in chairs:
		c.host_go_home()
	_set_phase(Phase.GRID, "%s started a race! Into the chairs: %d s" % [who(player.peer_id), int(GRID_S)])
	_until_ms = Time.get_ticks_msec() + int(GRID_S * 1000)


## Chairs nobody races go to the pit, so they aren't in the way.
func _clear_track() -> void:
	for c: RaceChair in chairs:
		c.host_go_pit()


func _tell(text: String, big: bool = false) -> void:
	for p: Node in get_tree().get_nodes_in_group("players"):
		if room().contains_point((p as Player).global_position):
			hub.host_note((p as Player).peer_id, text, big)


func _set_phase(p: Phase, text: String, banner: String = "") -> void:
	_c_phase.rpc(p, banner if banner != "" else text)
	if text != "":
		_tell(text)


@rpc("authority", "call_local", "reliable")
func _c_phase(p: int, banner: String) -> void:
	phase = p as Phase
	if banner_label:
		banner_label.text = banner


@rpc("authority", "call_local", "reliable")
func _c_banner(text: String) -> void:
	if banner_label:
		banner_label.text = text


## Host -> one racer: onto your grid spot (each player owns their own position).
@rpc("authority", "call_local", "reliable")
func _c_grid(at: Transform3D) -> void:
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	if me and me.seat is RaceChair:
		me.velocity = Vector3.ZERO
		me.grid_spot = at.origin + Vector3.UP * 0.05
		me.global_position = me.grid_spot
		me.set("_yaw", at.basis.get_euler().y)


func _physics_process(_delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var now := Time.get_ticks_msec()
	match phase:
		Phase.GRID:
			var seated := _seated()
			if now >= _until_ms or (seated.size() >= 2 and seated.size() == mini(Net.players.size(), chairs.size())):
				_line_up(seated)
		Phase.COUNT:
			var left := ceili((_until_ms - now) / 1000.0)
			if left != _beep and left > 0:
				_beep = left
				_tell(str(left), true)
			if now >= _until_ms:
				_go()
		Phase.GO:
			_track(now)


func _seated() -> Array[RaceChair]:
	return chairs.filter(func(c: RaceChair) -> bool: return c.occupant_id != 0)


func _line_up(seated: Array[RaceChair]) -> void:
	if seated.is_empty():
		_set_phase(Phase.IDLE, "Nobody took a chair. Race cancelled.", idle_text())
		return
	racers = {}
	for i: int in seated.size():
		var c := seated[i]
		_c_grid.rpc_id(c.occupant_id, chairs[i].home)
		racers[c.occupant_id] = {"sector": SECTORS - 1, "laps": -1, "lap_ms": 0, "best": 0.0, "done": false}
	_clear_track()
	_beep = 0
	_finished = 0
	_until_ms = Time.get_ticks_msec() + int(COUNT_S * 1000)
	_set_phase(Phase.COUNT, "", "On your marks...")


func _go() -> void:
	_go_ms = Time.get_ticks_msec()
	for peer: int in racers:
		racers[peer]["lap_ms"] = _go_ms
	_set_phase(Phase.GO, "", "GO GO GO")
	_tell("GO!", true)
	hub.host_float(room().to_global(Vector3(BreakRoom.TRACK_C.x - 2.2, 1.9, BreakRoom.TRACK_C.y)), "GO!", "whoosh")


func _track(now: int) -> void:
	var sitting := _seated().map(func(c: RaceChair) -> int: return c.occupant_id)
	for peer: int in racers.keys():
		var r: Dictionary = racers[peer]
		if r["done"]:
			continue
		if not peer in sitting:
			racers.erase(peer)
			_clear_track()
			_tell("%s fell out of the race." % who(peer))
			continue
		var p := Player.find(get_tree(), peer)
		if p and advance(r, room().to_local(p.global_position)):
			_lap(peer, r, now)
	if racers.values().all(func(r: Dictionary) -> bool: return r["done"]) or now - _go_ms > int(MAX_S * 1000):
		racers = {}
		_set_phase(Phase.IDLE, "", idle_text())
		for c: RaceChair in chairs:
			c.host_go_home()


## Moves a racer on to the next twelfth of the track if that's where they are, inside the tape.
## True when that takes them over the start line.
static func advance(r: Dictionary, at: Vector3) -> bool:
	var lane := lane_pos(at)
	if lane.x < BreakRoom.TRACK_IN - SLACK or lane.x > BreakRoom.TRACK_OUT + SLACK:
		return false
	var next := (int(r["sector"]) + 1) % SECTORS
	if int(lane.y * SECTORS) != next:
		return false
	r["sector"] = next
	return next == 0


func _lap(peer: int, r: Dictionary, now: int) -> void:
	r["laps"] += 1
	if int(r["laps"]) == 0:
		return  # over the start line from the grid
	var s := (now - int(r["lap_ms"])) / 1000.0
	r["lap_ms"] = now
	if float(r["best"]) == 0.0 or s < float(r["best"]):
		r["best"] = s
	if int(r["laps"]) < LAPS:
		hub.host_note(peer, "Lap %d: %.2f s" % [r["laps"], s])
		_c_banner.rpc("%s: lap %d of %d" % [who(peer), int(r["laps"]) + 1, LAPS])
		return
	r["done"] = true
	_finished += 1
	_tell("%s finishes %s! Best lap %.2f s" % [who(peer), ["1st", "2nd", "3rd", "4th"][clampi(_finished - 1, 0, 3)], r["best"]])
	hub.host_float(room().to_global(Vector3(BreakRoom.TRACK_C.x - 2.2, 1.9, BreakRoom.TRACK_C.y)), "%s: FINISH" % who(peer), "fanfare" if _finished == 1 else "ding")
	hub.host_score(peer, id(), snappedf(r["best"], 0.01))


## Track coordinates of a point in the room frame: x = distance from the track's spine (the lane is TRACK_IN to
## TRACK_OUT), y = how far round from the start line, 0 to 1, in racing direction (-Z along the door side first).
static func lane_pos(at: Vector3) -> Vector2:
	var half := BreakRoom.TRACK_HALF
	var q := Vector2(at.x, at.z) - BreakRoom.TRACK_C
	var d := q - Vector2(0, clampf(q.y, -half, half))
	var mid := (BreakRoom.TRACK_IN + BreakRoom.TRACK_OUT) / 2.0
	var arc := PI * mid
	var total := 4.0 * half + 2.0 * arc
	var t: float
	if q.y < -half:
		t = half + atan2(-d.y, -d.x) * mid
	elif q.y > half:
		t = 3.0 * half + arc + atan2(d.y, d.x) * mid
	elif d.x > 0.0:
		t = half + arc + (q.y + half)
	else:
		t = -q.y
	return Vector2(d.length(), fposmod(t / total, 1.0))


static func idle_text() -> String:
	return "%d LAPS · 1 TO 4 CHAIRS\nHit the button" % LAPS


func host_drop(peer: int) -> void:
	racers.erase(peer)


func host_stop() -> void:
	racers = {}
	for c: RaceChair in chairs:
		if c.occupant_id != 0:
			var p := Player.find(get_tree(), c.occupant_id)
			if p:
				p.client_set_seat.rpc_id(p.peer_id, NodePath())
			c.host_vacate(c.occupant_id)
		c.host_go_home()
	_c_phase.rpc(Phase.IDLE, idle_text())


func host_sync(peer: int) -> void:
	_c_phase.rpc_id(peer, phase, banner_label.text if banner_label else "")
