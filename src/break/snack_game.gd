class_name SnackGame
extends BreakGame
## P18-09: the vending machine. Free, random, and stuck one time in five. Snacks are there to be thrown.

const DROPS: Array[String] = ["B4: crisps. You pressed A1.", "It gives you a can of fizzy coffee. Nobody ordered that.", "A chocolate bar. The date on it is a year.", "Clunk. Success, probably."]
const STUCK: Array[String] = ["It's stuck. Hanging by one corner. Kick it.", "The spiral stops. So does your heart. Kick it.", "It has kept your snack. Kick it."]
const KICKS: int = 3

var snacks: Array[BreakProp] = []
var _kicks: int = 0


func id() -> String:
	return "snacks"


func verb_ing() -> String:
	return "snacking"


func prompt(_key: String, _player: Player) -> String:
	return "[E] Get a snack (or kick it, if it's stuck)"


func host_use(_key: String, _player: Player) -> void:
	if _kicks > 0:
		_kicks -= 1
		hub.host_float(station.global_position + Vector3.UP * 1.6, "KICK!" if _kicks > 0 else "It lets go.", "rattle")
		if _kicks == 0:
			_vend()
	elif randf() < 0.2:
		_kicks = KICKS
		hub.host_float(station.global_position + Vector3.UP * 1.6, STUCK[randi() % STUCK.size()], "jam")
	else:
		station.say(DROPS[randi() % DROPS.size()])
		_vend()


func _vend() -> void:
	var free := snacks.filter(func(s: BreakProp) -> bool: return s.parked)
	var s: BreakProp = free[randi() % free.size()] if not free.is_empty() else BreakProp.next_from(snacks)
	if s:
		s.host_drop_at(station.to_global(Vector3(-0.13, 0.45, 0.55)), station.global_basis.z * 0.6)
		hub.host_float(s.global_position, "", "thunk")


func host_stop() -> void:
	_kicks = 0
	for s: BreakProp in snacks:
		s.host_park()
