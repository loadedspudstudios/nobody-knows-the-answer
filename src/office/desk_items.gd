class_name DeskItems
extends Node
## P28-09/10: everybody's three things, on the desk they claimed, with their nameplate. The host deals them out of one pool
## of twelve DeskToys. They follow you when you switch desks, go home when a case starts and when their owner calls them,
## and wait on the desk while a dropped player is away. Nothing else in the game looks at them.

const DESKS: Array[String] = ["LeadDesk", "ForensicBench", "IntelDesk", "FieldDesk", "OpenDesk"]
## Where they stand on every desk, clear of the screen, the printer label maker and the spots evidence lands on:
## beside the lamp, and two on top of the monitor.  [the middle of the underside, turned by]
const SPOTS: Array[Array] = [[Vector3(-0.68, 0.782, 0.20), 0.45], [Vector3(-0.17, 1.242, -0.10), 0.15], [Vector3(0.055, 1.242, -0.10), -0.15]]

signal seats_changed

var seats: Dictionary = {}  # everyone: desk node -> peer whose things stand there
var toys: Array[DeskToy] = []
var plates: Dictionary = {}  # desk node -> NamePlate

# --- host only ---
var _out: Dictionary = {}  # peer -> [desk, [kind on spot 0, 1, 2]] as it was last laid out


static func of(from: Node) -> DeskItems:
	return from.get_tree().current_scene.get_node_or_null("DeskItems") as DeskItems


func owner_of(desk: String) -> int:
	return int(seats.get(desk, 0))


func _director() -> Director:
	return get_parent().get_node("Director") as Director


## Same nodes in the same order on every peer.
func build(office: Node) -> void:
	for i: int in Net.MAX_PLAYERS * AgentFile.SLOTS:
		var t := DeskToy.spare("DeskToy%d" % i)
		toys.append(t)
		add_child(t)
	for id: String in DESKS:
		var desk := office.get_node(id) as Node3D
		var role_plate := desk.get_node("RolePlate") as Node3D
		var plate := NamePlate.make(id, ((role_plate.get_child(0)) as Label3D).text if id != "OpenDesk" else "SPARE DESK")
		plate.position = Vector3(role_plate.position.x, 0.78, role_plate.position.z)
		desk.add_child(plate)
		plates[id] = plate
	seats_changed.connect(_show_plates)
	Net.roster_changed.connect(_on_roster)
	var d := _director()
	d.claims_changed.connect(host_arrange)
	d.roles_changed.connect(host_arrange)
	Net.player_returning.connect(_on_returning)
	Net.player_added.connect(func(id: int) -> void:
		if Net.is_host() and id != 1:
			_c_seats.rpc_id(id, seats))
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n in [Session.State.BRIEFING, Session.State.INVESTIGATION]:
			host_all_home())
	_show_plates()


func _show_plates() -> void:
	for id: String in plates:
		(plates[id] as NamePlate).show_owner(owner_of(id))
		((get_parent().get_node(id) as Node3D).get_node("RolePlate") as Node3D).visible = owner_of(id) == 0


func _on_roster() -> void:
	host_arrange()
	_show_plates()  # names


# --- host ---------------------------------------------------------------------------------------------

## Whose desk is whose. In the lobby that is the claim (the first one, when two people want the same desk). In a case it is
## the role; with two roles it is the desk they already had, or claimed, and else the first.
func _deal_seats() -> Dictionary:
	var d := _director()
	var out := {}
	if d.roles.is_empty():
		for peer: int in d.claims:
			var id: String = Roles.DESKS[d.claims[peer]]
			if not out.has(id) and Net.players.has(peer):
				out[id] = peer
		return out
	for peer: int in d.roles:
		var mine: Array = (d.roles[peer] as Array).map(func(r: String) -> String: return Roles.DESKS[r])
		if mine.is_empty() or Net._info(peer).is_empty():
			continue
		var had: Variant = seats.find_key(peer)
		var claimed: String = Roles.DESKS.get(d.claims.get(peer, ""), "")
		out[had if had != null and had in mine else (claimed if claimed in mine else mine[0])] = peer
	return out


func host_arrange() -> void:
	if not Net.is_host():
		return
	var now := _deal_seats()
	if now != seats:
		_c_seats.rpc(now)
	for peer: int in _out.keys():
		if now.find_key(peer) == null:
			for t: DeskToy in _of(peer):
				_put_away(t)
			_out.erase(peer)
	for desk: String in now:
		_lay_out(now[desk], desk)


func _lay_out(peer: int, desk: String) -> void:
	var want: Array = AgentFile.of(peer)["desk"]
	var had: Array = _out.get(peer, ["", [-1, -1, -1]])
	for spot: int in AgentFile.SLOTS:
		var old := int(had[1][spot])
		if had[0] == desk and old == int(want[spot]):
			continue  # leave it where it is, also when somebody has walked off with it
		if old >= 0:
			var gone := _find(peer, spot)
			if gone:
				_put_away(gone)
	_out[peer] = [desk, want.duplicate()]
	for spot: int in AgentFile.SLOTS:
		if int(want[spot]) >= 0 and _find(peer, spot) == null:
			for t: DeskToy in toys:
				if t.owner_id == DeskToy.NOBODY:
					t.owner_id = peer
					t.spot = spot
					t.kind = int(want[spot])
					_send_home(t)
					break


func _of(peer: int) -> Array:
	return toys.filter(func(t: DeskToy) -> bool: return t.owner_id == peer)


func _find(peer: int, spot: int) -> DeskToy:
	for t: DeskToy in _of(peer):
		if t.spot == spot:
			return t
	return null


func _put_away(t: DeskToy) -> void:
	t.host_park()
	t.owner_id = DeskToy.NOBODY
	t.spot = -1


func home_of(t: DeskToy) -> Transform3D:
	var desk := get_parent().get_node(NodePath(_out[t.owner_id][0])) as Node3D
	var at: Array = SPOTS[t.spot]
	return desk.global_transform * Transform3D(Basis(Vector3.UP, at[1]), (at[0] as Vector3) + Vector3.UP * t.rest_height)


func _send_home(t: DeskToy) -> void:
	t.host_stand(home_of(t))


func host_call_back(peer: int) -> void:
	for t: DeskToy in _of(peer):
		_send_home(t)
	var desk: Variant = seats.find_key(peer)
	if desk != null:
		_c_called.rpc(NodePath(str(desk)))


func host_all_home() -> void:
	if Net.is_host():
		for t: DeskToy in toys:
			if t.owner_id != DeskToy.NOBODY:
				_send_home(t)


## P16-02: back under a new peer id. Their desk was kept, so the things on it just change hands on paper.
func _on_returning(id: int, old: int) -> void:
	if not Net.is_host() or not _out.has(old):
		return
	_out[id] = _out[old]
	_out.erase(old)
	for t: DeskToy in _of(old):
		t.owner_id = id
	var now := seats.duplicate()
	now[_out[id][0]] = id
	_c_seats.rpc(now)


# --- host -> everyone ------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_seats(now: Dictionary) -> void:
	seats = now
	seats_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_called(desk: NodePath) -> void:
	Sfx.play_at(get_parent().get_node(desk) as Node3D, "ding", -8.0, 10.0, 1.3)
