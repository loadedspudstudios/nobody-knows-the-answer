class_name CoffeeGame
extends BreakGame
## P18-07: the Supervisor wants a coffee. The order describes a cup, a brew and an extra in his own words; make it in
## 3 steps before he loses interest. Each right one brings a sillier, faster order. One mistake ends the streak.

const STEPS: Array[String] = ["1. THE CUP", "2. THE BREW", "3. THE EXTRA"]
const OPTIONS: Array = [
	["Thimble", "Mug", "Bucket"],
	["Espresso", "Decaf", "Yesterday's"],
	["Oat foam", "Hot sauce", "A single tear"],
]
## His words for each option, in the same order as OPTIONS.
const WORDS: Array = [
	[["in something a mouse would find snug", "in the smallest vessel known to science"],
		["in a normal cup, like a normal person", "in the one that says WORLD'S OKAYEST BOSS"],
		["in something with a handle and a mop next to it", "in a container I could bathe in"]],
	[["strong enough to interview suspects by itself", "so short and angry it reminds me of my brother"],
		["with nothing in it that could wake me up", "that only pretends to be coffee"],
		["with a bit of history to it", "that has already seen things"]],
	[["with a little cloud that has never met a cow", "with some frothy cereal on top"],
		["that hurts me back", "with a splash of something the fire brigade should know about"],
		["finished with genuine sadness", "seasoned by an intern's performance review"]],
]
const FIRST_S: float = 22.0
const FASTER_S: float = 2.0
const MIN_S: float = 9.0
const GOOD: Array[String] = ["Acceptable. Again.", "I've had worse. Yours, mostly.", "Hm. Drinkable. Another."]
const BAD: Array[String] = ["What is THIS? I asked for coffee, not a cry for help.", "I'm pouring this into the plant. The plant is crying.", "You're on tea duty. We don't have tea."]

var runs: Dictionary = {}  # host: peer -> {streak, order: [i, i, i], step, shuffle, until_ms}


func id() -> String:
	return "coffee"


func verb_ing() -> String:
	return "fancy coffee"


func prompt(_key: String, _player: Player) -> String:
	return "[E] Take the Supervisor's coffee order"


func host_use(_key: String, player: Player) -> void:
	if runs.has(player.peer_id):
		return
	runs[player.peer_id] = {"streak": 0}
	_new_order(player.peer_id)


static func seconds_for(streak: int) -> float:
	return maxf(MIN_S, FIRST_S - FASTER_S * streak)


func _new_order(peer: int) -> void:
	var r: Dictionary = runs[peer]
	r["order"] = [randi() % 3, randi() % 3, randi() % 3]
	var parts: Array = []
	for i: int in 3:
		var w: Array = WORDS[i][r["order"][i]]
		parts.append(w[randi() % w.size()])
	r["text"] = "\"One coffee, %s, %s, %s.\"" % [parts[1], parts[0], parts[2]]
	r["step"] = 0
	hub.host_float(station.global_position + Vector3.UP * 2.2, r["text"].replace(", with", ",\nwith"), "intercom" if int(r["streak"]) == 0 else "")  # onlookers may help
	r["until_ms"] = Time.get_ticks_msec() + int(seconds_for(r["streak"]) * 1000)
	_ask(peer)


func _ask(peer: int) -> void:
	var r: Dictionary = runs[peer]
	var order := [0, 1, 2]
	order.shuffle()
	r["shuffle"] = order
	var step: int = r["step"]
	hub.host_ask(peer, self, "COFFEE ORDER %d" % (int(r["streak"]) + 1), "%s\n\n%s" % [r["text"], STEPS[step]],
		order.map(func(i: int) -> String: return OPTIONS[step][i]), maxf(0.1, (int(r["until_ms"]) - Time.get_ticks_msec()) / 1000.0))


func host_answer(peer: int, pick: int) -> void:
	if not runs.has(peer):
		return
	var r: Dictionary = runs[peer]
	if pick < 0 or Time.get_ticks_msec() > int(r["until_ms"]) + 600 or int(r["shuffle"][pick]) != int(r["order"][r["step"]]):
		_end(peer, pick >= 0)
		return
	r["step"] += 1
	if int(r["step"]) < 3:
		_ask(peer)
		return
	r["streak"] += 1
	hub.host_float(station.global_position + Vector3.UP * 1.9, "%s: %d in a row\n\"%s\"" % [who(peer), r["streak"], GOOD[randi() % GOOD.size()]], "ding")
	hub.host_score(peer, id(), r["streak"])
	_new_order(peer)


func _end(peer: int, mistake: bool) -> void:
	var n: int = runs[peer]["streak"]
	runs.erase(peer)
	hub.host_close(peer)
	var line := BAD[randi() % BAD.size()] if mistake else "Too late. I've made my own. It's soup."
	hub.host_note(peer, "SUPERVISOR: %s (%d in a row)" % [line, n])
	hub.host_float(station.global_position + Vector3.UP * 1.9, line, "vote_no")


func host_drop(peer: int) -> void:
	runs.erase(peer)


func host_stop() -> void:
	runs = {}
