class_name PlanesGame
extends BreakGame
## P18-05: paper planes. Fold 1 of 3 designs, throw it, and the flight is measured to the first thing it touches.
## Hitting a colleague is not a record, but it is a result.

const NAMES: Array[String] = ["The Dart (fast and straight)", "The Glider (slow and floaty)", "The Brick (a brick)"]
const SHORT: Array[String] = ["dart", "glider", "brick"]
## Per design: throw strength multiplier, gravity, air drag per second, sideways wander (m/s2).
const FLIGHT: Array[Dictionary] = [
	{"throw": 1.2, "gravity": 0.5, "drag": 0.5, "wander": 0.3},
	{"throw": 0.72, "gravity": 0.15, "drag": 0.35, "wander": 0.9},
	{"throw": 0.7, "gravity": 0.95, "drag": 0.2, "wander": 0.0},
]
const BONKS: Array[String] = ["BONK. {name} has been served.", "Direct hit on {name}. It's an airmail delivery.", "{name} was in the flight path. Classic {name}."]
const MIN_M: float = 1.0

var planes: Array[BreakProp] = []
var last_label: Label3D
var _wander: Dictionary = {}  # host: plane -> phase


func id() -> String:
	return "planes"


func verb_ing() -> String:
	return "air traffic"


func prompt(_key: String, player: Player) -> String:
	return "" if player.is_holding() else "[E] Fold a paper plane"


func host_use(_key: String, player: Player) -> void:
	if not player.is_holding():
		hub.host_ask(player.peer_id, self, "FOLD A PLANE", "One sheet, one chance at glory. Longest flight goes on the board.", NAMES)


func host_answer(peer: int, pick: int) -> void:
	var player := Player.find(get_tree(), peer)
	var p := BreakProp.next_from(planes)
	if pick < 0 or player == null or p == null or not p.host_give(player):
		return
	p.design = pick
	p.strength = FLIGHT[pick]["throw"]
	p.display_name = "paper plane"
	hub.host_note(peer, "Throw it (left click) down the runway. Aim a little up.")


func setup_plane(p: BreakProp) -> void:
	planes.append(p)
	p.thrown.connect(_on_thrown)
	p.landed.connect(_on_landed)


func _on_thrown(p: BreakProp, _peer: int) -> void:
	p.out_since_ms = Time.get_ticks_msec()
	p.gravity_scale = FLIGHT[p.design]["gravity"]
	_wander[p] = randf() * TAU
	if not hub.is_open():
		p.thrower = 0
		p.gravity_scale = 1.0


func _physics_process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	for p: BreakProp in planes:
		if p.holder_id != 0 or p.thrower == 0 or p.touched:
			continue
		if Time.get_ticks_msec() - p.out_since_ms > 12000:
			_on_landed(p, null)
			continue
		var f := FLIGHT[p.design]
		var v := p.linear_velocity * exp(-float(f["drag"]) * delta)
		var side := v.cross(Vector3.UP).normalized()
		v += side * sin(Time.get_ticks_msec() * 0.0017 + float(_wander.get(p, 0.0))) * float(f["wander"]) * delta
		p.linear_velocity = v
		p.angular_velocity = Vector3.ZERO
		if v.length() > 0.3 and absf(v.normalized().y) < 0.98:
			p.global_basis = Basis.looking_at(v, Vector3.UP, true)  # the nose (+Z) leads


func _on_landed(p: BreakProp, on: Node) -> void:
	var peer := p.thrower
	p.thrower = 0
	p.gravity_scale = 1.0
	p.linear_velocity *= 0.3
	if on == Player.find(get_tree(), peer) or not hub.is_open():
		return
	var m := flight_length(p.from, p.global_position)
	if on is Player:
		var them := on as Player
		hub.host_float(them.global_position + Vector3.UP * 2.3, BONKS[randi() % BONKS.size()].replace("{name}", who(them.peer_id)), "thunk")
		hub.host_note(them.peer_id, "BONK! %s hit you with a paper plane." % who(peer))
		return
	if m < MIN_M:
		return
	_c_last.rpc("LAST FLIGHT\n%s\n%.1f m (%s)" % [who(peer), m, SHORT[p.design]])
	hub.host_float(p.global_position + Vector3.UP * 0.4, "%.1f m" % m, "paper")
	hub.host_score(peer, id(), snappedf(m, 0.1))


static func flight_length(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


@rpc("authority", "call_local", "reliable")
func _c_last(text: String) -> void:
	if last_label:
		last_label.text = text


func host_stop() -> void:
	for p: BreakProp in planes:
		p.gravity_scale = 1.0
		p.host_park()
