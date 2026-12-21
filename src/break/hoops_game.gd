class_name HoopsGame
extends BreakGame
## P18-02: paper basketball. Take a crumpled misprint from the recycling box, stand behind the line, and throw at
## one of 3 bins (worth 1, 2 and 3). A streak keeps adding up until you miss.

const RIM_R: float = 0.2
const RIM_LOW: float = 0.06
const RIM_TOP: float = 0.46
const GIVE_UP_MS: int = 5000
const NET_LINES: Array[String] = ["Nothing but net!", "SWISH. HR has been informed.", "Filed. Correctly. For once."]
const MISS_LINES: Array[String] = ["Off the rim. Like your career.", "The bin has moved. (It hasn't.)", "That was a good misprint, too."]

var balls: Array[BreakProp] = []
var streak: Dictionary = {}  # host: peer -> {n, pts}


func id() -> String:
	return "hoops"


func verb_ing() -> String:
	return "basketball"


func prompt(_key: String, player: Player) -> String:
	return "" if player.is_holding() else "[E] Take a crumpled misprint"


func host_use(_key: String, player: Player) -> void:
	var b := BreakProp.next_from(balls)
	if b and b.host_give(player):
		hub.host_note(player.peer_id, "Throw it (left click) from behind the line. Near bin 1, middle 2, far 3.")


func setup_ball(b: BreakProp) -> void:
	balls.append(b)
	b.thrown.connect(_on_thrown)


func _on_thrown(b: BreakProp, peer: int) -> void:
	b.out_since_ms = Time.get_ticks_msec()
	if not hub.is_open() or not room().contains_point(b.from):
		b.thrower = 0
	elif room().to_local(b.from).z < BreakRoom.HOOP_LINE_Z - 0.15:
		if room().to_local(b.from).x > BreakRoom.HOOP_LANE_X - 0.7:
			hub.host_note(peer, "Behind the line! That one doesn't count.")
		b.thrower = 0


func _physics_process(_delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or room() == null:
		return
	for b: BreakProp in balls:
		if b.thrower == 0 or b.holder_id != 0:
			continue
		var bin := bin_at(room().to_local(b.global_position))
		var age := Time.get_ticks_msec() - b.out_since_ms
		if bin >= 0:
			_make(b, bin)
		elif b.global_position.y < 0.1 or age > GIVE_UP_MS:
			_miss(b)


## Which bin holds this point (room frame), or -1.
static func bin_at(p: Vector3) -> int:
	for i: int in BreakRoom.HOOP_BINS.size():
		if p.y > RIM_LOW and p.y < RIM_TOP and Vector2(p.x, p.z).distance_to(BreakRoom.HOOP_BINS[i]) < RIM_R:
			return i
	return -1


func _make(b: BreakProp, bin: int) -> void:
	var peer := b.thrower
	b.thrower = 0
	b.linear_velocity *= 0.2  # no popping back out
	var s: Dictionary = streak.get_or_add(peer, {"n": 0, "pts": 0})
	s["n"] += 1
	s["pts"] += bin + 1
	var line := NET_LINES[randi() % NET_LINES.size()] if not b.touched else "In off the %s!" % ["rim", "board", "paperwork"][randi() % 3]
	hub.host_float(b.global_position + Vector3.UP * 0.9, "%s\n+%d  (%s: %d in a row, %d pts)" % [line, bin + 1, who(peer), s["n"], s["pts"]], "ding")
	hub.host_score(peer, id(), s["pts"])
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if b.holder_id == 0 and b.thrower == 0 and bin_at(room().to_local(b.global_position)) >= 0:
			b.host_park())


func _miss(b: BreakProp) -> void:
	var peer := b.thrower
	b.thrower = 0
	var s: Dictionary = streak.get(peer, {"n": 0, "pts": 0})
	streak.erase(peer)
	if int(s["n"]) > 1:
		hub.host_float(b.global_position + Vector3.UP * 0.6, "%s's streak ends at %d (%d pts)" % [who(peer), s["n"], s["pts"]], "vote_no")
	elif randf() < 0.35:
		hub.host_float(b.global_position + Vector3.UP * 0.6, MISS_LINES[randi() % MISS_LINES.size()])


func host_drop(peer: int) -> void:
	streak.erase(peer)


func host_stop() -> void:
	streak = {}
	for b: BreakProp in balls:
		b.host_park()
