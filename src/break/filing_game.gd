class_name FilingGame
extends BreakGame
## P18-08: the filing challenge. Sheets fall for 45 s; put each one in the right one of 3 cabinets. Solo, or two people
## working together (one total) or against each other. The host keeps the answers and the count.

signal began(info: Dictionary)  # on each player's screen
signal tally(mine: int, theirs: int)
signal ended(text: String)

enum Mode { SOLO, COOP, VERSUS }

const SECONDS: float = 45.0
const WAIT_S: float = 30.0
const SHEETS: int = 60
const CABINETS: Array[String] = ["CRIMES", "RECEIPTS", "LUNCH"]
const PAPERS: Array = [
	["Stolen pumpkin, large", "Man seen fleeing in socks", "Second lighthouse robbed", "Karaoke-related incident", "Anonymous tip (rude)", "Missing: one millionaire", "Fingerprint, sticky", "Ransom note, bad spelling"],
	["Stapler x1, $4.99", "Trench coat dry cleaning", "14 pizzas, wrong office", "Printer repair, again", "Magnifying glass, bulk buy", "Parking fine, unmarked car", "Disguise moustaches (12)", "Office plant (replacement)"],
	["Ham sandwich, DO NOT TOUCH", "Soup of the day: beige", "Dave's yoghurt", "Leftover cake rota", "Who ate my bagel?", "Tuna, dated last May", "One (1) communal banana", "Fridge cleaning, urgent"],
]

var session: Dictionary = {}  # host: {mode, peers: [], until_ms, running, lists: {peer: [[text, cabinet]]}, next: {peer: i}, points: {peer: n}}


func id() -> String:
	return "filing"


func verb_ing() -> String:
	return "competitive filing"


func prompt(_key: String, _player: Player) -> String:
	return "[E] Filing challenge (%d s)" % int(SECONDS)


func host_use(_key: String, player: Player) -> void:
	var peer := player.peer_id
	if session.is_empty():
		hub.host_ask(peer, self, "FILING CHALLENGE", "Sheets fall for %d seconds. Crimes, receipts or lunch? File them right." % int(SECONDS),
			["On my own", "Two of us, together", "Two of us, against each other"])
	elif session["running"]:
		hub.host_note(peer, "Someone's filing. Give them a minute.")
	elif not peer in (session["peers"] as Array):
		(session["peers"] as Array).append(peer)
		_start()


func host_answer(peer: int, pick: int) -> void:
	if pick < 0:
		return
	if not session.is_empty():
		hub.host_note(peer, "Someone beat you to the cabinets. Press E to join them.")
		return
	session = {"mode": pick, "peers": [peer], "running": false, "until_ms": Time.get_ticks_msec() + int(WAIT_S * 1000)}
	if pick == Mode.SOLO:
		_start()
	else:
		station.say("%s needs a filing partner! Press E here." % who(peer))
		hub.host_note(peer, "Waiting for a second filer: %d s." % int(WAIT_S))


static func make_list(n: int) -> Array:
	var out: Array = []
	while out.size() < n:
		var bag: Array = []
		for c: int in 3:
			for t: String in PAPERS[c]:
				bag.append([t, c])
		bag.shuffle()
		out.append_array(bag)
	return out.slice(0, n)


func _start() -> void:
	session["running"] = true
	session["until_ms"] = Time.get_ticks_msec() + int(SECONDS * 1000)
	session["lists"] = {}
	session["next"] = {}
	session["points"] = {}
	for p: int in session["peers"]:
		var list := make_list(SHEETS)
		session["lists"][p] = list
		session["next"][p] = 0
		session["points"][p] = 0
	for p: int in session["peers"]:
		var other := _other(p)
		_c_begin.rpc_id(p, {"mode": session["mode"], "partner": who(other) if other != 0 else "", "seconds": SECONDS,
			"sheets": (session["lists"][p] as Array).map(func(s: Array) -> String: return s[0])})


func _other(peer: int) -> int:
	for p: int in session.get("peers", []):
		if p != peer:
			return p
	return 0


@rpc("authority", "call_local", "reliable")
func _c_begin(info: Dictionary) -> void:
	began.emit(info)


@rpc("any_peer", "call_local", "reliable")
func request_file(i: int, cabinet: int) -> void:
	if multiplayer.is_server():
		var from := multiplayer.get_remote_sender_id()
		host_file(1 if from == 0 else from, i, cabinet)


## Host: sheet number i goes in this cabinet (-1 = it hit the floor). Right +1, wrong -1, floor 0.
func host_file(peer: int, i: int, cabinet: int) -> void:
	if session.is_empty() or not session["running"] or not (session["next"] as Dictionary).has(peer) or i != int(session["next"][peer]) or i >= SHEETS:
		return
	session["next"][peer] = i + 1
	if cabinet >= 0:
		var right: bool = cabinet == int(session["lists"][peer][i][1])
		session["points"][peer] = maxi(0, int(session["points"][peer]) + (1 if right else -1))
	for p: int in session["peers"]:
		var other := _other(p)
		_c_tally.rpc_id(p, session["points"][p], session["points"][other] if other != 0 else -1)


@rpc("authority", "call_local", "reliable")
func _c_tally(mine: int, theirs: int) -> void:
	tally.emit(mine, theirs)


## The player pressed Esc.
@rpc("any_peer", "call_local", "reliable")
func request_quit() -> void:
	if multiplayer.is_server():
		var from := multiplayer.get_remote_sender_id()
		host_drop(1 if from == 0 else from)


func _process(_delta: float) -> void:
	if session.is_empty() or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	if Time.get_ticks_msec() >= int(session["until_ms"]):
		if session["running"]:
			_finish()
		else:
			hub.host_note(session["peers"][0], "Nobody came. File alone, or try again.")
			session = {}


func _finish() -> void:
	var s := session
	session = {}
	var peers: Array = s["peers"]
	var pts: Dictionary = s["points"]
	var text := "%s filed %d sheets." % [who(peers[0]), pts[peers[0]]]
	if peers.size() == 2:
		var a: int = pts[peers[0]]
		var b: int = pts[peers[1]]
		if s["mode"] == Mode.COOP:
			text = "%s and %s filed %d sheets together." % [who(peers[0]), who(peers[1]), a + b]
		elif a == b:
			text = "A draw, %d each. Management is disappointed in both." % a
		else:
			text = "%s wins, %d to %d!" % [who(peers[0] if a > b else peers[1]), maxi(a, b), mini(a, b)]
	station.say(text)
	for p: int in peers:
		if Net.players.has(p):
			_c_end.rpc_id(p, text)
			hub.host_score(p, id(), pts[p])


@rpc("authority", "call_local", "reliable")
func _c_end(text: String) -> void:
	ended.emit(text)


func host_drop(peer: int) -> void:
	if session.is_empty() or not peer in (session["peers"] as Array):
		return
	(session["peers"] as Array).erase(peer)
	if Net.players.has(peer):
		_c_end.rpc_id(peer, "")
	if (session["peers"] as Array).is_empty():
		session = {}


func host_stop() -> void:
	for p: int in session.get("peers", []):
		if Net.players.has(p):
			_c_end.rpc_id(p, "")
	session = {}
