class_name Distractions
extends Node
## Phase 5: the living office. The host runs a distraction director (P5-01) that fires one individual
## distraction every 60-120 s (never the same player twice within 60 s) and one team-wide Fire Drill
## at 60% of the case timer. Also owns the coffee buff, the Supervisor's intercom, lobby fun and the
## office ghosts' actions. Everything is host-decided; clients get small "this happened" messages.

signal changed
signal call_received(text: String, tip: bool)
signal intercom_said(text: String)
signal bingo_changed

const GAP_MIN: float = 60.0
const GAP_MAX: float = 120.0
const MIN_PER_PLAYER: int = 2
const MAX_PER_PLAYER: int = 4
const PLAYER_COOLDOWN: float = 60.0
const TEAM_AT: float = 0.6
const JAM_PRESSES: int = 6  # ~3 s of mashing E
const HELPER_WINDOW_MS: int = 1000
const RING_SECONDS: float = 25.0
const TIP_CHANCE: float = 1.0 / 3.0
const DRILL_SECONDS: float = 20.0
const LOCK_SECONDS: float = 25.0
const BREW_SECONDS: float = 5.0
const CAFFEINE_SECONDS: float = 180.0
const CAFFEINE_SPEED: float = 1.1
const ASSEMBLY_POINT: Vector3 = Vector3(7.0, 0.0, 5.3)
const ASSEMBLY_RADIUS: float = 1.6
const MUFFLE_RANGE: float = 3.5
const GHOST_COOLDOWNS: Dictionary = {"possess": 10.0, "rattle": 15.0, "flicker": 30.0}
const MAX_LOBBY_SHEETS: int = 4

const JOKE_CALLS: Array[String] = [
	"\"Hi, I'd like to order a large pizza with extra evidence.\" Click.",
	"\"Is this the agency? My cat is looking at me weird. Can you investigate?\"",
	"\"This is your car's extended warranty calling. Your car is also a suspect.\"",
	"\"Wrong number. But while I have you: do you know where my keys are?\"",
	"\"Hello, it's the printer. I'm calling from inside the office.\"",
]
const JAM_LINES: Array[String] = [
	"{name}, the printer is jammed. You broke it. You fix it.",
	"{name}. The printer. AGAIN.",
	"Printer jam! {name}, that's on you.",
]
const PHONE_LINES: Array[String] = [
	"{name}! Phone! Answer the phone!",
	"{name}, are you going to get that? Somebody get that. {name}, get that.",
	"The phone is ringing, {name}. It's for you. I didn't check. Answer it.",
]
const DRILL_LINES: Array[String] = [
	"FIRE DRILL. Everyone to the assembly point by the exit. You have twenty seconds. Leave the evidence.",
]
const PRANK_LINES: Array[String] = [
	"Who is this? Is this a prank call? I can see you through the blinds.",
	"No, my refrigerator is not running. It's walking. Get back to work.",
	"You've reached the Supervisor. I'm in a meeting. With myself.",
]
const COVER_PAGES: Array[String] = [
	"COVER PAGE\nThis page intentionally left suspicious.",
	"COVER PAGE\nTPS REPORT (do not read)",
	"COVER PAGE\nHAVE YOU TRIED TURNING THE CASE OFF AND ON AGAIN?",
	"COVER PAGE\nWHY ARE YOU LIKE THIS",
]

## Off in the autotest, which triggers each distraction itself.
var auto: bool = true

# --- replicated (client view) ---
var jammed: bool = false
var jam_progress: float = 0.0
var phone_ringing: bool = false
var phone_target: int = 0
var drill_until_ms: int = 0
var lock_until_ms: int = 0
var caffeinated: Dictionary = {}  # peer -> local ticks_msec when it wears off
var my_bingo: Array = []  # P14-06: this ghost's haunt bingo card [{text, done}]

# --- host only ---
var _rng := RandomNumberGenerator.new()
var _next_ms: int = 0
var _team_done: bool = false
var _start_ms: int = 0
var _total_s: float = 0.0
var _hits: Dictionary = {}  # peer -> {"n", "t"} (see choose())
var _last_late: Array = []
var _presses: Dictionary = {}  # peer -> ms of last press
var _ring_until: int = 0
var _brew_until: Dictionary = {}  # peer -> ms
var _ghost_ready: Dictionary = {}  # "peer:action" -> ms
var fired: Array = []  # host log for tests: [{kind, target, t}]
var _bingo: Dictionary = {}  # P14-06: ghost peer -> [{text, action, target, done}]
var bingo_sent: Dictionary = {}  # peer -> [cards] (autotest privacy check)


func _office() -> Node:
	return get_parent()


func _director() -> Director:
	return _office().get_node("Director") as Director


func _inv() -> Investigation:
	return _office().get_node("Investigation") as Investigation


func _scale() -> float:
	return _director().lab_scale()


func _ready() -> void:
	_rng.randomize()
	auto = not OS.get_cmdline_user_args().has("--autotest")
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			_reset_case_effects()
		if n == Session.State.LOBBY:
			_bingo = {}
			my_bingo = []
			bingo_changed.emit())


# --- host lifecycle --------------------------------------------------------------------

func host_begin(total_seconds: float) -> void:
	_start_ms = Time.get_ticks_msec()
	_total_s = total_seconds
	_team_done = false
	_hits = {}
	fired = []
	for n: Node in _cover_pages():
		n.queue_free()  # the lobby's silly cover pages don't belong in a case
	_next_ms = _start_ms + int(_rng.randf_range(GAP_MIN, GAP_MAX) * _scale() * 1000)
	_c_state.rpc(false, 0.0, false, 0, 0.0, 0.0)


func _reset_case_effects() -> void:
	jammed = false
	jam_progress = 0.0
	phone_ringing = false
	phone_target = 0
	drill_until_ms = 0
	lock_until_ms = 0
	_ring_until = 0
	changed.emit()


func stations_locked() -> bool:
	return Time.get_ticks_msec() < lock_until_ms


func printer_jammed() -> bool:
	return jammed


func _process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var now := Time.get_ticks_msec()
	if phone_ringing and now >= _ring_until:
		_stop_ring(0, "")
		host_intercom("Nobody answered the phone. Unbelievable. It was probably important.")
	for peer: int in _brew_until.keys():
		if now >= int(_brew_until[peer]):
			_brew_until.erase(peer)
			_c_caffeinated.rpc(peer, CAFFEINE_SECONDS * _brew_scale())
	if drill_until_ms > 0 and now >= drill_until_ms:
		_drill_check()
	if not auto or Session.state != Session.State.INVESTIGATION or _total_s <= 0.0:
		return
	if _director().clock_paused:  # P16-03: the office holds its breath while the case clock is paused
		_start_ms += int(round(delta * 1000))
		_next_ms += int(round(delta * 1000))
		return
	var elapsed := (now - _start_ms) / 1000.0
	if not _team_done and elapsed >= TEAM_AT * _total_s:
		_team_done = true
		host_fire_drill()
	elif now >= _next_ms:
		var s := _scale()
		var peers := _eligible_peers()
		var pick := choose(elapsed / s, peers, _hits, jammed, phone_ringing, 1.0, _rng)
		_next_ms = now + int(next_gap(elapsed / s, _total_s / s, peers, _hits, _rng) * s * 1000)
		match str(pick.get("kind", "")):
			"jam":
				host_jam(int(pick["target"]))
			"phone":
				host_ring(int(pick["target"]))


func _eligible_peers() -> Array:
	var out: Array = []
	for p: int in _director().roles:
		if Net.players.has(p) and not (_director().roles[p] as Array).is_empty():
			out.append(p)
	out.sort()
	return out


## P5-01: the rules of the director, shared by the live game and the schedule preview the tests run,
## so the rules are tested exactly as they play.
## hits: peer -> {"n": distractions so far, "t": seconds when last hit}.
static func choose(now_s: float, peers: Array, hits: Dictionary, is_jammed: bool, is_ringing: bool, scale: float, rng: RandomNumberGenerator) -> Dictionary:
	var ok: Array = peers.filter(func(p: int) -> bool:
		var h: Dictionary = hits.get(p, {})
		return h.is_empty() or (now_s - float(h["t"]) >= PLAYER_COOLDOWN * scale and int(h["n"]) < MAX_PER_PLAYER))
	if ok.is_empty():
		return {}
	var kinds: Array = []
	if not is_jammed:
		kinds.append("jam")
	if not is_ringing:
		kinds.append("phone")
	if kinds.is_empty():
		return {}
	# Fairness: whoever has had the fewest distractions goes next (ties broken at random).
	var fewest := 999
	for p: int in ok:
		fewest = mini(fewest, int((hits.get(p, {"n": 0}) as Dictionary)["n"]))
	var pool: Array = ok.filter(func(p: int) -> bool: return int((hits.get(p, {"n": 0}) as Dictionary)["n"]) == fewest)
	var target: int = pool[rng.randi_range(0, pool.size() - 1)]
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	hits[target] = {"n": int((hits.get(target, {"n": 0}) as Dictionary)["n"]) + 1, "t": now_s}
	return {"kind": kind, "target": target, "t": now_s}


static func next_gap(now_s: float, total_s: float, peers: Array, hits: Dictionary, rng: RandomNumberGenerator) -> float:
	## 60-120 s, but hurry up (60 s) when someone still owes their 2 distractions and time is short.
	var owed := 0
	for p: int in peers:
		owed += maxi(0, MIN_PER_PLAYER - int((hits.get(p, {"n": 0}) as Dictionary)["n"]))
	var left := total_s - now_s
	if owed > 0 and left / owed < (GAP_MIN + GAP_MAX) / 2.0 + 10.0:
		return GAP_MIN
	return rng.randf_range(GAP_MIN, GAP_MAX)


static func plan(total_s: float, peers: Array, seed: int) -> Array:
	## Dry run of a whole case at real timings: every distraction the director would fire.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array = []
	var hits := {}
	var team_at := TEAM_AT * total_s
	var team_done := false
	var t := rng.randf_range(GAP_MIN, GAP_MAX)
	while t < total_s:
		if not team_done and team_at <= t:
			out.append({"kind": "fire_drill", "target": 0, "t": team_at})
			team_done = true
		var pick := choose(t, peers, hits, false, false, 1.0, rng)
		if not pick.is_empty():
			out.append(pick)
		t += next_gap(t, total_s, peers, hits, rng)
	if not team_done:
		out.append({"kind": "fire_drill", "target": 0, "t": team_at})
	return out


# --- P5-06: the Supervisor's intercom ------------------------------------------------------

func host_intercom(text: String) -> void:
	_c_intercom.rpc(text)


@rpc("authority", "call_local", "reliable")
func _c_intercom(text: String) -> void:
	var speaker := _office().get_node_or_null("IntercomSpeaker") as Node3D
	if speaker:
		Sfx.play_at(speaker, "intercom", -2.0, 40.0)
		var tw := speaker.create_tween()
		tw.tween_property(speaker, "scale", Vector3.ONE * 1.25, 0.1)
		tw.tween_property(speaker, "scale", Vector3.ONE, 0.25)
	intercom_said.emit(text)
	_director().toast.emit("📢 SUPERVISOR: " + text)


# --- fixtures hook (printer, phone, coffee, Supervisor's door) ------------------------------

func fixture_prompt(f: Fixture, player: Player) -> String:
	if _director().is_ghost(player.peer_id) and str(f.name) in ["Printer", "Telephone", "CoffeeMachine"]:
		return "Your ghostly hands pass right through the %s" % f.display_name
	match str(f.name):
		"Printer":
			if jammed:
				return "[E] Mash to clear the jam (%d%%)" % int(jam_progress * 100)
		"Telephone":
			if phone_ringing:
				return "[E] Answer the phone!"
		"CoffeeMachine":
			if caffeinated.has(player.peer_id) and Time.get_ticks_msec() < int(caffeinated[player.peer_id]):
				return "[E] Brew another (you're already buzzing)"
			return "[E] Brew coffee (5 s)"
	return ""


func host_fixture(f: Fixture, player: Player) -> bool:
	## Returns true when the Phase 5 logic handled the press (otherwise the fixture tells its joke).
	var peer := player.peer_id
	var ghost := _director().is_ghost(peer)
	match str(f.name):
		"Printer":
			if ghost:
				return true
			if jammed:
				host_fix_press(peer)
				return true
			if Session.state == Session.State.LOBBY:
				_lobby_cover_page(peer)
				return true
		"Telephone":
			if ghost:
				return true
			if phone_ringing:
				host_answer(peer, -1.0)
				return true
			if Session.state == Session.State.LOBBY:
				host_intercom(PRANK_LINES[_rng.randi_range(0, PRANK_LINES.size() - 1)])
				return true
		"CoffeeMachine":
			if ghost:
				return true
			host_brew(peer)
			return true
		"SupervisorDoor":
			var room := _office().get_node_or_null("SupervisorRoom") as SupervisorRoom
			if room:
				room.host_knock()  # P18-16: he checks who it is
			host_intercom(f.lines[_rng.randi_range(0, f.lines.size() - 1)].trim_prefix("INTERCOM: '").trim_suffix("'"))
			return true
	return false


# --- P5-02: printer jam ------------------------------------------------------------------

func host_jam(target: int) -> void:
	if jammed:
		return
	jammed = true
	jam_progress = 0.0
	_presses = {}
	fired.append({"kind": "jam", "target": target})
	_c_jam.rpc(true, 0.0)
	host_intercom(JAM_LINES[_rng.randi_range(0, JAM_LINES.size() - 1)].replace("{name}", Net.display_name(target)))


func host_fix_press(peer: int) -> void:
	if not jammed:
		return
	var now := Time.get_ticks_msec()
	if caffeinated.has(peer) and now < int(caffeinated[peer]):
		jam_progress = 1.0  # coffee makes you a printer whisperer
	else:
		var helped := false
		for other: int in _presses:
			if other != peer and now - int(_presses[other]) <= HELPER_WINDOW_MS:
				helped = true
		jam_progress += (2.0 if helped else 1.0) / JAM_PRESSES
	_presses[peer] = now
	if jam_progress >= 0.999:
		jammed = false
		jam_progress = 0.0
		_c_jam.rpc(false, 0.0)
		_c_toast_all.rpc("%s cleared the printer jam." % Net.display_name(peer))
	else:
		_c_jam.rpc(true, jam_progress)


@rpc("authority", "call_local", "reliable")
func _c_jam(on: bool, progress: float) -> void:
	var was := jammed
	jammed = on
	jam_progress = progress
	var printer := _office().get_node_or_null("Printer") as Node3D
	if printer:
		var light := printer.get_node_or_null("JamLight") as OmniLight3D
		if light == null:
			light = OmniLight3D.new()
			light.name = "JamLight"
			light.light_color = Color(1, 0.1, 0.05)
			light.light_energy = 2.5
			light.omni_range = 2.5
			light.position = Vector3(0, 1.3, 0)
			printer.add_child(light)
			var tag := Label3D.new()
			tag.name = "JamTag"
			tag.text = "JAMMED!"
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.font_size = 64
			tag.pixel_size = 0.004
			tag.outline_size = 14
			tag.modulate = Color(1, 0.2, 0.15)
			tag.position = Vector3(0, 1.6, 0)
			printer.add_child(tag)
		light.visible = on
		(printer.get_node("JamTag") as Label3D).visible = on
		(printer.get_node("JamTag") as Label3D).text = "JAMMED! %d%%" % int(progress * 100) if on else ""
		if on and not was:
			Sfx.play_at(printer, "jam", 0.0)
		elif was and not on:
			Sfx.play_at(printer, "ding", 0.0)
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_toast_all(text: String) -> void:
	_director().toast.emit(text)


# --- P5-03: ringing phone ------------------------------------------------------------------

func host_ring(target: int) -> void:
	if phone_ringing:
		return
	phone_ringing = true
	phone_target = target
	_ring_until = Time.get_ticks_msec() + int(RING_SECONDS * maxf(_scale(), 0.2) * 1000)
	fired.append({"kind": "phone", "target": target})
	_c_ring.rpc(true, target)
	host_intercom(PHONE_LINES[_rng.randi_range(0, PHONE_LINES.size() - 1)].replace("{name}", Net.display_name(target)))


func host_answer(peer: int, roll: float) -> String:
	## Returns "tip" or "joke" (for tests). Only the answerer hears the call.
	if not phone_ringing:
		return ""
	var r := roll if roll >= 0.0 else _rng.randf()
	var tips: Array = _director()._current.get("phone_tips", [])
	var kind := "joke"
	var text: String = JOKE_CALLS[_rng.randi_range(0, JOKE_CALLS.size() - 1)]
	if r < TIP_CHANCE and not tips.is_empty() and Session.state == Session.State.INVESTIGATION:
		kind = "tip"
		text = tips[_rng.randi_range(0, tips.size() - 1)]
	_c_call.rpc_id(peer, text, kind == "tip")
	_stop_ring(peer, kind)
	return kind


func _stop_ring(answered_by: int, _kind: String) -> void:
	phone_ringing = false
	phone_target = 0
	_c_ring.rpc(false, answered_by)


@rpc("authority", "call_local", "reliable")
func _c_ring(on: bool, who: int) -> void:
	phone_ringing = on
	phone_target = who if on else 0
	var phone := _office().get_node_or_null("Telephone") as Node3D
	if phone:
		var tag := phone.get_node_or_null("RingTag") as Label3D
		if tag == null:
			tag = Label3D.new()
			tag.name = "RingTag"
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.font_size = 56
			tag.pixel_size = 0.0022
			tag.outline_size = 14
			tag.modulate = Color(1, 0.9, 0.2)
			tag.position = Vector3(0, 0.75, 0)
			phone.add_child(tag)
		tag.text = "RING RING! (%s)" % Net.display_name(who) if on else ""
		if on:
			_ring_loop(phone)
		elif who != 0 and multiplayer.get_unique_id() != who:
			_director().toast.emit("%s answered the phone." % Net.display_name(who))
	changed.emit()


func _ring_loop(phone: Node3D) -> void:
	while phone_ringing and is_instance_valid(phone):
		Sfx.play_at(phone, "ring", 2.0, 25.0)
		var tw := phone.create_tween()
		for i: int in 6:
			tw.tween_property(phone, "rotation:z", 0.08 if i % 2 == 0 else -0.08, 0.05)
		tw.tween_property(phone, "rotation:z", 0.0, 0.05)
		await get_tree().create_timer(2.2).timeout


@rpc("authority", "call_local", "reliable")
func _c_call(text: String, tip: bool) -> void:
	call_received.emit(text, tip)
	_director().toast.emit(("📞 TIP-OFF (only you heard this): " if tip else "📞 ") + text)


func voice_muffled_near_phone(listener: Vector3) -> bool:
	## The ring drowns out voices for anyone standing next to the phone.
	var phone := _office().get_node_or_null("Telephone") as Node3D
	return phone_ringing and phone != null and phone.global_position.distance_to(listener) <= MUFFLE_RANGE


# --- P5-04: fire drill ----------------------------------------------------------------------

func host_fire_drill() -> void:
	if drill_until_ms > 0:
		return
	fired.append({"kind": "fire_drill", "target": 0})
	var s := _scale()
	var to_point := DRILL_SECONDS * s
	var lock := LOCK_SECONDS * s
	drill_until_ms = Time.get_ticks_msec() + int(to_point * 1000)
	_c_drill.rpc(to_point, lock)
	host_intercom(DRILL_LINES[0])


func _drill_check() -> void:
	drill_until_ms = 0
	var late: Array = []
	var inv := _inv()
	for p: int in _director().roles:
		var pl := Player.find(get_tree(), p)
		if pl == null:
			continue
		var flat := Vector2(pl.global_position.x - ASSEMBLY_POINT.x, pl.global_position.z - ASSEMBLY_POINT.z)
		if flat.length() > ASSEMBLY_RADIUS:
			late.append(p)
			for r: String in _director().roles[p]:
				if int(inv.paper.get(r, 0)) > 0:
					inv.paper[r] = int(inv.paper[r]) - 1
					break
	if not late.is_empty():
		inv._c_paper.rpc(inv.paper)
		host_intercom("%s didn't make it out. That's one sheet of paper each. Fire safety is no joke. Except this one." % ", ".join(late.map(func(p: int) -> String: return Net.display_name(p))))
	else:
		host_intercom("Everyone made it. Good. Back to work. The fire was fake. The deadline is real.")
	_c_drill_done.rpc(late)


func drill_late(peer: int) -> bool:
	return _last_late.has(peer)


@rpc("authority", "call_local", "reliable")
func _c_drill(seconds: float, lock_seconds: float) -> void:
	drill_until_ms = Time.get_ticks_msec() + int(seconds * 1000)
	lock_until_ms = Time.get_ticks_msec() + int(lock_seconds * 1000)
	var station := _office().get_node_or_null("StationUI")
	if station:
		station.call("close")
	var office := _office() as Node3D
	var alarm := Sfx.play_at(office, "alarm", -4.0, 60.0)
	if alarm:
		alarm.position = Vector3(0, 2.6, 0)
		alarm.finished.disconnect(alarm.queue_free)
		alarm.finished.connect(func() -> void:
			if Time.get_ticks_msec() < drill_until_ms:
				alarm.play()
			else:
				alarm.queue_free())
	_sprinklers(seconds)
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_drill_done(late: Array) -> void:
	drill_until_ms = 0
	_last_late = late
	changed.emit()


func _sprinklers(seconds: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mist := CPUParticles3D.new()
	mist.name = "Sprinklers"
	mist.amount = 600
	mist.lifetime = 1.6
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(9.5, 0.1, 6.5)
	mist.position = Vector3(0, 2.9, 0)
	mist.direction = Vector3.DOWN
	mist.spread = 8.0
	mist.initial_velocity_min = 1.0
	mist.initial_velocity_max = 2.0
	mist.gravity = Vector3(0, -2.0, 0)
	var drop := SphereMesh.new()
	drop.radius = 0.012
	drop.height = 0.03
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.85, 1.0, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = m
	mist.mesh = drop
	(_office() as Node3D).add_child(mist)
	get_tree().create_timer(maxf(seconds, 1.0)).timeout.connect(func() -> void:
		mist.emitting = false
		get_tree().create_timer(2.0).timeout.connect(mist.queue_free))


# --- P5-05: coffee ---------------------------------------------------------------------------

func _brew_scale() -> float:
	return _scale() if Session.state == Session.State.INVESTIGATION else 1.0


func host_brew(peer: int) -> void:
	if _brew_until.has(peer):
		return
	_brew_until[peer] = Time.get_ticks_msec() + int(BREW_SECONDS * _brew_scale() * 1000)
	_c_brewing.rpc(peer, BREW_SECONDS * _brew_scale())


@rpc("authority", "call_local", "reliable")
func _c_brewing(peer: int, seconds: float) -> void:
	var machine := _office().get_node_or_null("CoffeeMachine") as Node3D
	if machine == null:
		return
	Sfx.play_at(machine, "brew", -6.0)
	if peer == multiplayer.get_unique_id():
		_director().toast.emit("Brewing… (%ds)" % ceili(seconds))
	if DisplayServer.get_name() == "headless":
		return
	var steam := CPUParticles3D.new()
	steam.amount = 40
	steam.lifetime = 1.4
	steam.position = Vector3(0, 1.3, 0)
	steam.direction = Vector3.UP
	steam.spread = 15.0
	steam.initial_velocity_min = 0.3
	steam.initial_velocity_max = 0.6
	steam.gravity = Vector3(0, 0.2, 0)
	steam.scale_amount_min = 0.5
	steam.scale_amount_max = 1.2
	var puff := SphereMesh.new()
	puff.radius = 0.05
	puff.height = 0.1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = m
	steam.mesh = puff
	machine.add_child(steam)
	get_tree().create_timer(maxf(seconds, 0.5)).timeout.connect(func() -> void:
		steam.emitting = false
		get_tree().create_timer(1.5).timeout.connect(steam.queue_free))


@rpc("authority", "call_local", "reliable")
func _c_caffeinated(peer: int, seconds: float) -> void:
	caffeinated[peer] = Time.get_ticks_msec() + int(seconds * 1000)
	var machine := _office().get_node_or_null("CoffeeMachine") as Node3D
	if machine:
		Sfx.play_at(machine, "ding", -4.0)
	var pl := Player.find(get_tree(), peer)
	if pl:
		pl.speed_mult = CAFFEINE_SPEED
		get_tree().create_timer(seconds).timeout.connect(func() -> void:
			if is_instance_valid(pl) and Time.get_ticks_msec() >= int(caffeinated.get(peer, 0)):
				pl.speed_mult = 1.0)
	if peer == multiplayer.get_unique_id():
		_director().toast.emit("☕ CAFFEINATED for %d:%02d. Jam fixes are instant and you move 10%% faster." % [int(seconds) / 60, int(seconds) % 60])
	changed.emit()


func is_caffeinated(peer: int) -> bool:
	return caffeinated.has(peer) and Time.get_ticks_msec() < int(caffeinated[peer])


# --- P5-07: lobby fun -------------------------------------------------------------------------

func _cover_pages() -> Array:
	return get_tree().get_nodes_in_group("sheets").filter(func(n: Node) -> bool:
		return (n as Sheet).data.get("kind", "") == "cover" and not n.is_queued_for_deletion())


func _lobby_cover_page(peer: int) -> void:
	var lobby_sheets := _cover_pages()
	if lobby_sheets.size() >= MAX_LOBBY_SHEETS:
		(lobby_sheets[0] as Node).queue_free()
	var text: String = COVER_PAGES[_rng.randi_range(0, COVER_PAGES.size() - 1)]
	var printer := _office().get_node("Printer") as Node3D
	_inv().spawn_sheet({"title": "COVER PAGE", "text": text.trim_prefix("COVER PAGE\n"), "kind": "cover", "stamp": "", "eid": "", "role": "Printed by %s" % Net.display_name(peer)},
		printer.global_position + Vector3(0.0, 0.82, 0.5), Vector3(0, 0.5, 1.6))


# --- P5-09: office ghosts ---------------------------------------------------------------------

func ghost_ready_in(peer: int, action: String) -> float:
	var key := "%d:%s" % [peer, action]
	return maxf(0.0, (int(_ghost_ready.get(key, 0)) - Time.get_ticks_msec()) / 1000.0)


func host_ghost_action(peer: int, action: String, target_path: NodePath) -> bool:
	## Possess (grab a throwable), Rattle (shake furniture), Flicker (a desk lamp), each with a cooldown.
	if not _director().is_ghost(peer) or not GHOST_COOLDOWNS.has(action) or ghost_ready_in(peer, action) > 0.0:
		return false
	var pl := Player.find(get_tree(), peer)
	if pl == null:
		return false
	match action:
		"possess":
			var prop := get_node_or_null(target_path) as Prop
			if prop == null or prop is Sheet or prop.holder_id != 0 or pl.is_holding():
				return false
			if prop.global_position.distance_to(pl.global_position) > Player.INTERACT_RANGE + 1.0:
				return false
			prop.holder_id = peer
			prop.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			prop.freeze = true
			_c_ghost_fx.rpc("possess", prop.get_path(), peer)
		"rattle":
			var target := get_node_or_null(target_path) as Node3D
			if target is RoleDesk:
				target = target.get_parent() as Node3D  # shake the whole desk
			elif not (target is Prop or target is Fixture or target is Seat):
				return false
			if target == null or target is Player or target is Sheet or target.global_position.distance_to(pl.global_position) > 6.0:
				return false
			if target is Prop:
				var prop := target as Prop
				if prop.holder_id != 0:
					return false
				prop.apply_central_impulse(Vector3(randf_range(-0.6, 0.6), 2.2, randf_range(-0.6, 0.6)) * prop.mass)
				prop.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * prop.mass * 0.3)
			_c_ghost_fx.rpc("rattle", target.get_path(), peer)
		"flicker":
			var best: Node3D = null
			for l: Node in get_tree().get_nodes_in_group("lamps"):
				var lamp := l as Node3D
				if best == null or lamp.global_position.distance_to(pl.global_position) < best.global_position.distance_to(pl.global_position):
					best = lamp
			if best == null:
				return false
			_c_ghost_fx.rpc("flicker", best.get_path(), peer)
	_bingo_check(peer, action, get_node_or_null(target_path) if action != "flicker" else null)
	_ghost_ready["%d:%s" % [peer, action]] = Time.get_ticks_msec() + int(GHOST_COOLDOWNS[action] * 1000)
	_c_ghost_cd.rpc_id(peer, action, float(GHOST_COOLDOWNS[action]))
	return true


var _my_cd: Dictionary = {}  # client: action -> ticks_msec when ready


@rpc("authority", "call_local", "reliable")
func _c_ghost_cd(action: String, seconds: float) -> void:
	_my_cd[action] = Time.get_ticks_msec() + int(seconds * 1000)


func my_ghost_cooldown(action: String) -> float:
	return maxf(0.0, (int(_my_cd.get(action, 0)) - Time.get_ticks_msec()) / 1000.0)


@rpc("any_peer", "call_local", "reliable")
func request_ghost_action(action: String, target_path: NodePath) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	host_ghost_action(1 if id == 0 else id, action, target_path)


@rpc("authority", "call_local", "reliable")
func _c_ghost_fx(action: String, path: NodePath, _peer: int) -> void:
	var n := get_node_or_null(path) as Node3D
	if n == null:
		return
	match action:
		"possess":
			Sfx.play_at(n, "whoosh", -2.0)
		"rattle":
			Sfx.play_at(n, "rattle", 0.0)
			if n is Prop:
				return  # the host's physics already bounced it
			var base := n.position
			var tw := n.create_tween()
			for i: int in 10:
				tw.tween_property(n, "position", base + Vector3(randf_range(-0.04, 0.04), 0, randf_range(-0.04, 0.04)), 0.05)
			tw.tween_property(n, "position", base, 0.05)
		"flicker":
			var lamp := n as Light3D
			if lamp == null:
				return
			var energy := lamp.light_energy
			var tw := lamp.create_tween()
			for i: int in 12:
				tw.tween_property(lamp, "light_energy", 0.0 if i % 2 == 0 else energy, 0.125)
			tw.tween_property(lamp, "light_energy", energy, 0.1)


# --- P14-06: haunt bingo (a ghost-only goal, still no evidence data) -------------------------------

const BINGO_RATTLE: Array = [
	["desk:lead", "Rattle the Lead Investigator's desk"], ["desk:forensic", "Rattle the Forensic Analyst's bench"],
	["desk:intel", "Rattle the Intelligence Analyst's desk"], ["desk:field", "Rattle the Field Investigator's desk"],
	["seat", "Rattle a chair (someone may be in it)"], ["printer", "Rattle the printer"],
]
const BINGO_POSSESS: Array = [["prop", "Possess something and float it around"], ["board", "Possess something near the Investigation Board"]]
const BINGO_FLICKER: Array = [["lamp", "Flicker a lamp"]]


func host_bingo_for(peer: int) -> void:
	## Three pranks, one per ghost power. Made when a ghost appears; reset in the lobby.
	if not _director().is_ghost(peer):
		return
	if not _bingo.has(peer):
		var card: Array = []
		for pool: Array in [[BINGO_RATTLE, "rattle"], [BINGO_POSSESS, "possess"], [BINGO_FLICKER, "flicker"]]:
			var sq: Array = pool[0][_rng.randi_range(0, (pool[0] as Array).size() - 1)]
			card.append({"text": sq[1], "action": pool[1], "target": sq[0], "done": false})
		_bingo[peer] = card
	_send_bingo(peer)


func host_bingo(peer: int) -> Array:
	return _bingo.get(peer, [])


func _send_bingo(peer: int) -> void:
	var out: Array = (_bingo.get(peer, []) as Array).map(func(sq: Dictionary) -> Dictionary: return {"text": sq["text"], "done": sq["done"]})
	(bingo_sent.get_or_add(peer, []) as Array).append(out)
	_c_bingo.rpc_id(peer, out)


func _bingo_check(peer: int, action: String, target: Node) -> void:
	if not _bingo.has(peer):
		return
	var hit := false
	for sq: Dictionary in _bingo[peer]:
		if sq["done"] or sq["action"] != action or not _bingo_target(str(sq["target"]), target):
			continue
		sq["done"] = true
		hit = true
	if not hit:
		return
	_send_bingo(peer)
	if (_bingo[peer] as Array).all(func(sq: Dictionary) -> bool: return sq["done"]):
		_c_toast_all.rpc_id(peer, "👻 HAUNT BINGO! The office is officially haunted. Well done, spooky.")
		host_intercom("Facilities says the office is haunted. Facilities also says the coffee is decaf. Facilities lies.")


func _bingo_target(want: String, n: Node) -> bool:
	match want:
		"lamp":
			return true
		"prop":
			return n is Prop
		"board":
			var board := _office().get_node_or_null("InvestigationBoard") as Node3D
			return n is Prop and board != null and (n as Node3D).global_position.distance_to(board.global_position) < 5.0
		"seat":
			return n is Seat or (n != null and n.get_node_or_null("Seat") != null)
		"printer":
			return n != null and str(n.name) == "Printer"
	if want.begins_with("desk:"):
		var desk := n.get_node_or_null("Computer") as RoleDesk if n else null
		return desk != null and desk.role == want.trim_prefix("desk:")
	return false


@rpc("authority", "call_local", "reliable")
func _c_bingo(card: Array) -> void:
	my_bingo = card
	bingo_changed.emit()


# --- state sync for late joiners -------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_state(is_jammed: bool, progress: float, ringing: bool, target: int, drill_left: float, lock_left: float) -> void:
	jammed = is_jammed
	jam_progress = progress
	phone_ringing = ringing
	phone_target = target
	drill_until_ms = Time.get_ticks_msec() + int(drill_left * 1000) if drill_left > 0.0 else 0
	lock_until_ms = Time.get_ticks_msec() + int(lock_left * 1000) if lock_left > 0.0 else 0
	changed.emit()


func host_rekey(old: int, new: int) -> void:
	## P16-02: a rejoiner keeps their distraction count and whatever is left of their coffee.
	if _hits.has(old) and not _hits.has(new):
		_hits[new] = _hits[old]
	_hits.erase(old)
	if is_caffeinated(old) and Net.players.has(new) and not is_caffeinated(new):
		_buzz_left[new] = (int(caffeinated[old]) - Time.get_ticks_msec()) / 1000.0
	caffeinated.erase(old)
	_brew_until.erase(old)


func host_snapshot(to_pid: Dictionary) -> Dictionary:
	var now := Time.get_ticks_msec()
	var hits := {}
	for peer: int in _hits:
		if to_pid.has(peer):
			hits[to_pid[peer]] = _hits[peer]
	return {"ran_ms": now - _start_ms, "next_ms": _next_ms - now, "team_done": _team_done, "hits": hits.duplicate(true), "jam": jam_progress if jammed else -1.0}


func host_restore(s: Dictionary, to_peer: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	_start_ms = now - int(s["ran_ms"])
	_next_ms = now + int(s["next_ms"])
	_team_done = bool(s["team_done"])
	for pid: String in s["hits"]:
		if to_peer.has(pid):
			_hits[to_peer[pid]] = s["hits"][pid]
	if float(s["jam"]) >= 0.0:
		_c_jam.rpc(true, float(s["jam"]))


var _buzz_left: Dictionary = {}  # host: peer -> seconds of coffee to give back once they've spawned


func host_sync_to(peer: int) -> void:
	if _buzz_left.has(peer):
		_c_caffeinated.rpc(peer, _buzz_left[peer])
		_buzz_left.erase(peer)
	host_bingo_for(peer)
	var now := Time.get_ticks_msec()
	_c_state.rpc_id(peer, jammed, jam_progress, phone_ringing, phone_target, maxf(0.0, (drill_until_ms - now) / 1000.0), maxf(0.0, (lock_until_ms - now) / 1000.0))
