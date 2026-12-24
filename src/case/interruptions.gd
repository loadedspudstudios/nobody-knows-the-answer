class_name Interruptions
extends Node
## P19-05: things that go wrong in the office. The distraction Director (Distractions) decides when; this node runs them:
##   crash       one desk computer goes blue: hold [E] there to reboot it, or fetch IT
##   power cut   team event: every light and screen goes out and everyone's torch comes on
##   delivery    a parcel lands on somebody's desk and has to be moved
##   coffee      a puddle by somebody's desk: slip on it, or mop it up
##   paper       running into the printer's out tray scatters whatever is lying in it (not the Director's doing)
## The host decides everything. What clients are told is public (which desk, where the puddle is), never case data.

signal changed

const REBOOT_S: float = 4.0
const POWER_S: float = 20.0
const HOLD_RANGE: float = 3.8
const PARCEL_CLEAR: float = 0.9  # this far from the middle of the desk counts as out of the way
const PARCEL_HOME: Vector3 = Vector3(2.75, 0.17, 6.2)
const PARCEL_SPOT: Vector3 = Vector3(0.0, 0.945, 0.2)  # on a desk, in front of the screen
const PUDDLE_SPOT: Vector3 = Vector3(0.5, 0.0, 1.45)
const MOP_PRESSES: int = 5
const TRAY: Vector3 = Vector3(5.0, 0.5, -5.4)  # top of the printer's out tray
const TRAY_SIZE: Vector2 = Vector2(0.8, 0.7)
const BUMP_RANGE: float = 1.0
const BUMP_SPEED: float = 4.2  # running, not walking
const BUMP_COOLDOWN_MS: int = 8000

# --- every peer ---
var crashed: Dictionary = {}  # role -> peer it happened to
var power_until_ms: int = 0
var parcel_role: String = ""  # whose desk the parcel is on
var puddles: Dictionary = {}  # id -> Puddle
## The local player's reboot: {role, start, end}. Letting go of the key cancels it.
var my_reboot: Dictionary = {}
var hold_override: bool = false  # tests have no keyboard

# --- host only ---
var _reboots: Dictionary = {}  # role -> [peer, done_ms]
var _parcel_peer: int = 0
var _parcel_sure_ms: int = 0
var _next_puddle: int = 0
var _bump_ready_ms: int = 0
var _dark: Array = []  # what to put back when the lights return: [object, property, value]


func _office() -> Node3D:
	return get_parent() as Node3D


func _dist() -> Distractions:
	return _office().get_node("Distractions") as Distractions


func _director() -> Director:
	return _office().get_node("Director") as Director


func _staff() -> OfficeStaff:
	return _office().get_node_or_null("OfficeStaff") as OfficeStaff


func _scale() -> float:
	return _director().lab_scale()


func _ready() -> void:
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			_reset())


func _reset() -> void:
	for role: String in crashed.keys():
		_set_crashed(role, false)
	crashed = {}
	_reboots = {}
	my_reboot = {}
	_lights(true)
	power_until_ms = 0
	var box := parcel()
	if parcel_role != "" and box and multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		box.global_transform = Transform3D(Basis.IDENTITY, PARCEL_HOME)
	parcel_role = ""
	_parcel_peer = 0
	for id: int in puddles:
		(puddles[id] as Node).queue_free()
	puddles = {}
	changed.emit()


func desk_of(role: String) -> Node3D:
	return _office().get_node(NodePath(Roles.DESKS[role])) as Node3D


func _computer(role: String) -> RoleDesk:
	return desk_of(role).get_node_or_null("Computer") as RoleDesk


func _roles_of(peer: int) -> Array:
	return _director().roles.get(peer, [])


func _process(delta: float) -> void:
	_tick_mine()
	if power_until_ms != 0 and Time.get_ticks_msec() >= power_until_ms:
		power_until_ms = 0
		_lights(true)
		changed.emit()
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and Session.state == Session.State.INVESTIGATION:
			_dist().host_bark("power_back")
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	_tick_reboots()
	_tick_parcel()
	_tick_tray()
	if _director().clock_paused:
		for role: String in _reboots:
			_reboots[role][1] = int(_reboots[role][1]) + int(round(delta * 1000))


# --- computer crash ------------------------------------------------------------------------------------

func host_crash(target: int) -> void:
	var up: Array = _roles_of(target).filter(func(r: String) -> bool: return not crashed.has(r) and r != parcel_role)
	if up.is_empty():
		return
	var role: String = up[randi_range(0, up.size() - 1)]
	_dist().host_opened("crash", target)
	_c_crash.rpc(role, target)
	_dist().host_bark("crash", target)


## Host: it works again. fixer 0 = IT.
func host_fix(role: String, fixer: int) -> void:
	if not crashed.has(role):
		return
	_reboots.erase(role)
	_c_fixed.rpc(role, fixer)
	if crashed.is_empty():
		_dist().host_closed("crash")


@rpc("authority", "call_local", "reliable")
func _c_crash(role: String, target: int) -> void:
	crashed[role] = target
	_set_crashed(role, true)
	Sfx.play_at(desk_of(role), "glitch", 0.0)
	var ui := _office().get_node_or_null("StationUI") as Node
	if ui and ui.call("is_open") and str(ui.get("role")) == role:
		ui.call("close")
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_fixed(role: String, fixer: int) -> void:
	crashed.erase(role)
	_set_crashed(role, false)
	if my_reboot.get("role", "") == role:
		my_reboot = {}
	Sfx.play_at(desk_of(role), "ding", -2.0)
	_director().toast.emit("%s is back up. %s" % [Roles.STATIONS[role], "Thank you, IT." if fixer == 0 else "%s turned it off and on again." % Net.display_name(fixer)])
	changed.emit()


func _set_crashed(role: String, on: bool) -> void:
	var c := _computer(role)
	if c:
		c.set_crashed(on)


## What the desk computer says instead of its usual prompt ("" = nothing wrong here).
func desk_prompt(role: String, peer: int) -> String:
	if crashed.has(role):
		if _director().is_ghost(peer):
			return "It's crashed. For once it wasn't you."
		return "Hold [E] to reboot %s" % Roles.STATIONS[role]
	if parcel_role == role:
		return "There's a parcel in the way. Pick it up and put it somewhere else."
	return ""


## Host: a press on a desk computer. True when something is wrong with the desk, so the press doesn't open the station.
func host_desk_blocked(role: String, player: Player) -> bool:
	if crashed.has(role):
		var busy: bool = _reboots.has(role) and int(_reboots[role][0]) != player.peer_id
		if not _director().is_ghost(player.peer_id) and not busy:
			var secs := REBOOT_S * _scale()
			_reboots[role] = [player.peer_id, Time.get_ticks_msec() + int(secs * 1000)]
			_c_rebooting.rpc_id(player.peer_id, role, secs)
		return true
	if parcel_role == role:
		_c_note.rpc_id(player.peer_id, "There's a parcel on the keyboard. It's typing 'gggggggg'.")
		return true
	return false


@rpc("authority", "call_local", "reliable")
func _c_note(text: String) -> void:
	_director().toast.emit(text)


@rpc("authority", "call_local", "reliable")
func _c_rebooting(role: String, seconds: float) -> void:
	var now := Time.get_ticks_msec()
	my_reboot = {"role": role, "start": now, "end": now + int(seconds * 1000)}


func reboot_progress() -> float:
	if my_reboot.is_empty():
		return -1.0
	return clampf(float(Time.get_ticks_msec() - int(my_reboot["start"])) / maxf(1.0, int(my_reboot["end"]) - int(my_reboot["start"])), 0.0, 1.0)


func _tick_mine() -> void:
	if my_reboot.is_empty() or hold_override or Input.is_action_pressed("interact"):
		return
	request_let_go.rpc_id(1, my_reboot["role"])
	my_reboot = {}


@rpc("any_peer", "call_local", "reliable")
func request_let_go(role: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if _reboots.has(role) and int(_reboots[role][0]) == (1 if id == 0 else id):
		_reboots.erase(role)


func _tick_reboots() -> void:
	for role: String in _reboots.keys():
		var peer: int = _reboots[role][0]
		var pl := Player.find(get_tree(), peer)
		var c := _computer(role)
		if pl == null or c == null or pl.global_position.distance_to(c.global_position) > HOLD_RANGE:
			_reboots.erase(role)
			if pl:
				_c_reboot_lost.rpc_id(peer)
		elif Time.get_ticks_msec() >= int(_reboots[role][1]):
			host_fix(role, peer)
			Activity.note(self, peer, "room")


@rpc("authority", "call_local", "reliable")
func _c_reboot_lost() -> void:
	my_reboot = {}


# --- power cut -------------------------------------------------------------------------------------------

func power_out() -> bool:
	return Time.get_ticks_msec() < power_until_ms


func host_power_cut() -> void:
	if _dist().stations_locked() or _dist().drill_until_ms > 0:
		return
	_dist().fired.append({"kind": "power_cut", "target": 0})
	_c_power.rpc(POWER_S * _scale())
	_dist().host_bark("power")


@rpc("authority", "call_local", "reliable")
func _c_power(seconds: float) -> void:
	power_until_ms = Time.get_ticks_msec() + int(seconds * 1000)
	for ui_name: String in ["StationUI", "GadgetUI", "CctvUI", "ForensicsUI", "ExamUI", "ArchiveUI"]:
		var ui := _office().get_node_or_null(ui_name) as Node
		if ui and ui.has_method("is_open") and ui.call("is_open") and ui.has_method("close"):
			ui.call("close")
	_lights(false)
	changed.emit()


## Every peer: the mains go off (lights, glowing panels, screens, the sky colour behind the windows) or come back.
## Whatever was changed is put back exactly as it was; anything switched on meanwhile (the jam light) keeps working.
func _lights(on: bool) -> void:
	if on == _dark.is_empty():
		return
	for p: Node in get_tree().get_nodes_in_group("players"):
		(p as Player).set_torch(not on)
	Sfx.play_at(_office(), "power_up" if on else "power_down", 0.0, 60.0)
	if on:
		for d: Array in _dark:
			if is_instance_valid(d[0]):
				(d[0] as Object).set(d[1], d[2])
		_dark = []
		return
	for n: Node in _office().find_children("*", "Light3D", true, false):
		if not _in_player_or_stage(n):
			_darken(n, "light_cull_mask", 0)
	for n: Node in _office().find_children("*", "MeshInstance3D", true, false):  # ceiling panels, screens, LEDs
		var m := (n as MeshInstance3D).material_override as BaseMaterial3D
		if m and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not _in_player_or_stage(n):
			_darken(n, "visible", false)
	for n: Node in _office().find_children("*", "Label3D", true, false):  # painted signs don't glow in the dark
		if (n as Label3D).billboard == BaseMaterial3D.BILLBOARD_DISABLED and not n.is_in_group("glows") and not _in_player_or_stage(n):
			_darken(n, "shaded", true)
	for n: Node in get_tree().get_nodes_in_group("quality_env"):
		var env := (n as WorldEnvironment).environment
		_darken(env, "ambient_light_energy", 0.07)
		_darken(env, "background_color", Color(0.01, 0.012, 0.03))


func _darken(o: Object, property: String, value: Variant) -> void:
	_dark.append([o, property, o.get(property)])
	o.set(property, value)


func _in_player_or_stage(n: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != _office():
		if p is Player or p is SubViewport:
			return true
		p = p.get_parent()
	return false


# --- delivery -----------------------------------------------------------------------------------------------

func parcel() -> Prop:
	return _office().get_node_or_null("Props/Parcel") as Prop


func host_deliver(target: int, to_role: String = "") -> void:
	var held: Array = _roles_of(target).filter(func(r: String) -> bool: return not crashed.has(r))
	var p := parcel()
	if p == null or held.is_empty() or parcel_role != "":
		return
	var role: String = to_role if to_role != "" else held[randi_range(0, held.size() - 1)]
	_parcel_peer = target
	if p.holder_id != 0:
		p.host_release(Vector3.DOWN, 0.1)
	_parcel_sure_ms = Time.get_ticks_msec() + 500
	_put_parcel(role)
	_dist().host_opened("delivery", target)
	_c_parcel.rpc(role)
	if _staff():
		_staff().host_say("receptionist", "parcel", {"name": Net.display_name(target)})


func _put_parcel(role: String) -> void:
	var p := parcel()
	p.freeze = false
	p.sleeping = false
	p.global_transform = Transform3D(Basis(Vector3.UP, 0.12), desk_of(role).to_global(PARCEL_SPOT))
	p.linear_velocity = Vector3.ZERO
	p.angular_velocity = Vector3.ZERO


@rpc("authority", "call_local", "reliable")
func _c_parcel(role: String) -> void:
	parcel_role = role
	if role != "":
		Sfx.play_at(desk_of(role), "thunk", 2.0)
	changed.emit()


func _tick_parcel() -> void:
	if parcel_role == "":
		return
	var p := parcel()
	if Time.get_ticks_msec() < _parcel_sure_ms and p.holder_id == 0 and p.global_position.distance_to(desk_of(parcel_role).to_global(PARCEL_SPOT)) > 0.5:
		_put_parcel(parcel_role)  # physics can win against a teleport on a slow frame; insist
		return
	var off := p.global_position - desk_of(parcel_role).to_global(PARCEL_SPOT)
	if Vector2(off.x, off.z).length() < PARCEL_CLEAR and (p.holder_id != 0 or off.y > -0.3):
		return  # on the desk, or still being lifted off it
	_c_parcel.rpc("")
	_dist().host_closed("delivery")
	_c_toast.rpc("Parcel moved. It's now somebody else's problem.")


@rpc("authority", "call_local", "reliable")
func _c_toast(text: String) -> void:
	_director().toast.emit(text)


# --- coffee spill ------------------------------------------------------------------------------------------------

func host_spill(target: int) -> void:
	var held := _roles_of(target)
	if held.is_empty():
		return
	var at := desk_of(held[0]).to_global(PUDDLE_SPOT)
	at.y = 0.0
	_dist().host_opened("coffee", target)
	host_puddle(at)
	if _staff():
		_staff().host_spilled(at)


func host_puddle(at: Vector3) -> int:
	_next_puddle += 1
	_c_puddle.rpc(_next_puddle, at, 0.0)
	return _next_puddle


@rpc("authority", "call_local", "reliable")
func _c_puddle(id: int, at: Vector3, mopped: float) -> void:
	if puddles.has(id):
		return
	var p := Puddle.make(id)
	p.position = at
	_office().add_child(p)
	p.set_mopped(mopped)
	puddles[id] = p
	Sfx.play_at(p, "splat", 0.0)
	changed.emit()


## Host: one push of the mop (by a player), or all of it at once (the Janitor).
func host_mop(id: int, peer: int, share: float = 1.0 / MOP_PRESSES) -> void:
	if not puddles.has(id):
		return
	var done: float = (puddles[id] as Puddle).mopped + share
	_c_mopped.rpc(id, done)
	if peer != 0:
		Activity.note(self, peer, "room")
	if puddles.is_empty():
		_dist().host_closed("coffee")


@rpc("authority", "call_local", "reliable")
func _c_mopped(id: int, done: float) -> void:
	var p := puddles.get(id) as Puddle
	if p == null:
		return
	Sfx.play_at(p, "mop", -2.0, 14.0, randf_range(0.9, 1.1))
	p.set_mopped(done)
	if done >= 0.999:
		puddles.erase(id)
		get_tree().create_timer(0.4).timeout.connect(p.queue_free)
		p.collision_layer = 0
	changed.emit()


## The player's own peer noticed a foot in the coffee. The host checks, takes whatever they held, and tells everyone.
@rpc("any_peer", "call_local", "reliable")
func request_slipped(id: int) -> void:
	if not multiplayer.is_server() or not puddles.has(id):
		return
	var who := multiplayer.get_remote_sender_id()
	who = 1 if who == 0 else who
	var pl := Player.find(get_tree(), who)
	if pl == null or pl.global_position.distance_to((puddles[id] as Node3D).global_position) > Puddle.RADIUS + 1.5:
		return
	for n: Node in get_tree().get_nodes_in_group("props"):
		if (n as Prop).holder_id == who:
			(n as Prop).host_release(-pl.global_basis.z + Vector3.UP, 4.0)
	_c_slipped.rpc(who)


@rpc("authority", "call_local", "reliable")
func _c_slipped(who: int) -> void:
	var pl := Player.find(get_tree(), who)
	if pl:
		Sfx.play_at(pl, "slip", 0.0)


# --- the printer's out tray -----------------------------------------------------------------------------------------

## Sheets lying in the tray right now (host).
func tray_sheets() -> Array:
	return get_tree().get_nodes_in_group("sheets").filter(func(n: Node) -> bool:
		var s := n as Sheet
		var off := s.global_position - TRAY
		return s.holder_id == 0 and absf(off.x) <= TRAY_SIZE.x / 2 + 0.05 and absf(off.z) <= TRAY_SIZE.y / 2 + 0.05 and off.y > -0.1 and off.y < 0.5)


func _tick_tray() -> void:
	if Session.state != Session.State.INVESTIGATION or Time.get_ticks_msec() < _bump_ready_ms:
		return
	for n: Node in get_tree().get_nodes_in_group("players"):
		var pl := n as Player
		var off := pl.global_position - TRAY
		if pl.ghost or pl.anim_speed < BUMP_SPEED or Vector2(off.x, off.z).length() > BUMP_RANGE:
			continue
		if tray_sheets().size() >= 2:
			host_scatter(pl.peer_id)
			return


func host_scatter(by: int) -> void:
	_bump_ready_ms = Time.get_ticks_msec() + BUMP_COOLDOWN_MS
	for n: Node in tray_sheets():
		var s := n as Sheet
		s.sleeping = false
		s.linear_velocity = Vector3(randf_range(-2.8, 2.8), randf_range(2.0, 3.4), randf_range(1.2, 3.6))
		s.angular_velocity = Vector3(randf_range(-1.2, 1.2), randf_range(-8, 8), randf_range(-1.2, 1.2))  # flat spin: on edge they dig into the floor
	_c_scattered.rpc(by)


@rpc("authority", "call_local", "reliable")
func _c_scattered(by: int) -> void:
	Sfx.play_at(_office().get_node("Printer") as Node3D, "paper", 4.0)
	_director().toast.emit("%s ran into the out tray. Paper everywhere." % Net.display_name(by))


# --- P16: dropping out and coming back ---------------------------------------------------------------------------------

func host_dropped(peer: int) -> void:
	for role: String in _reboots.keys():
		if int(_reboots[role][0]) == peer:
			_reboots.erase(role)


func host_rekey(old: int, new: int) -> void:
	for role: String in crashed:
		if crashed[role] == old:
			crashed[role] = new
	if _parcel_peer == old:
		_parcel_peer = new


## A resumed case starts with a tidy office, so there is no snapshot. This is for someone who walks in halfway.
func host_sync_to(peer: int) -> void:
	for role: String in crashed:
		_c_crash.rpc_id(peer, role, crashed[role])
	if power_out():
		_c_power.rpc_id(peer, (power_until_ms - Time.get_ticks_msec()) / 1000.0)
	if parcel_role != "":
		_c_parcel.rpc_id(peer, parcel_role)
	for id: int in puddles:
		var p := puddles[id] as Puddle
		_c_puddle.rpc_id(peer, id, p.position, p.mopped)
