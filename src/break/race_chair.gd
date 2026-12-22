class_name RaceChair
extends Seat
## P18-04: a racing office chair. While someone sits in it, it goes where they go (Player._drive moves the player,
## every peer glues the chair to them), so there is nothing extra to synchronise until they stand up.

const PUSH: float = 5.6
const DRAG: float = 0.9
const BOUNCE: float = 0.45

var race: RaceGame
var home: Transform3D  # its spot on the starting grid (global)
var pit: Transform3D  # against the wall, out of the way of a race (global)


func _ready() -> void:
	super._ready()
	process_priority = 10  # after the players have moved, so the chair never trails its driver
	Net.player_added.connect(func(peer: int) -> void:
		if multiplayer.is_server() and peer != 1:
			_c_place.rpc_id(peer, global_transform))


func locked() -> bool:
	return race != null and race.phase == RaceGame.Phase.COUNT


func get_prompt(player: Player) -> String:
	if not race.hub.is_open():
		return race.hub.closed_line("racing")
	return super.get_prompt(player)


func host_interact(player: Player) -> void:
	if occupant_id == 0 and (not race.hub.is_open() or player.is_holding()):
		return
	super.host_interact(player)
	if occupant_id == 0:
		_c_place.rpc(global_transform)


func host_vacate(peer_id: int) -> void:
	if occupant_id == peer_id:
		super.host_vacate(peer_id)
		_c_place.rpc(global_transform)


func host_go_home() -> void:
	if occupant_id == 0:
		_c_place.rpc(home)


## Off the track while others race.
func host_go_pit() -> void:
	if occupant_id == 0:
		_c_place.rpc(pit)


@rpc("authority", "call_local", "reliable")
func _c_place(at: Transform3D) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, at.basis.get_euler().y), Vector3(at.origin.x, 0.0, at.origin.z))


func _physics_process(_delta: float) -> void:
	collision_layer = 0 if occupant_id != 0 else 1


func _process(_delta: float) -> void:
	if occupant_id == 0:
		return
	var p := Player.find(get_tree(), occupant_id)
	if p and p.sitting:
		global_position = p.global_position
		global_rotation = Vector3(0, p.global_rotation.y, 0)
