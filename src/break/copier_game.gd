class_name CopierGame
extends BreakGame
## P18-03: photocopier selfies. Hop on, pick 1 of 3 poses, and it prints a halftone copy of your character: a real
## sheet you can carry, pin on the doodle board or leave on someone's desk. Gone when a case starts.

const POSES: Array[String] = ["Thumbs up", "You there!", "Hands in the air"]
const CAPTIONS: Array[String] = ["Employee of the Moment", "Exhibit A: poor judgement", "Do not fax", "Last seen near the copier", "Copy 1 of far too many", "Warranty now void"]
const MAX_COPIES: int = 6
const SCAN_S: float = 1.4

var seat: Seat
var glow: OmniLight3D


func id() -> String:
	return "copier"


func verb_ing() -> String:
	return "photocopied body parts"


func prompt(_key: String, player: Player) -> String:
	return "" if player.is_holding() or seat.occupant_id != 0 else "[E] Sit on the photocopier"


func host_use(_key: String, player: Player) -> void:
	if seat.occupant_id != 0 or player.is_holding():
		return
	seat.host_interact(player)
	hub.host_ask(player.peer_id, self, "PHOTOCOPIER", "The glass is warm. How should history remember you?", POSES)


func host_answer(peer: int, pick: int) -> void:
	if seat.occupant_id != peer:
		return
	if pick < 0:
		_down(peer)
		return
	_c_scan.rpc()
	await get_tree().create_timer(SCAN_S).timeout
	if not hub.is_open():
		return
	if seat.occupant_id == peer:
		_down(peer)
	if not Net.players.has(peer):
		return
	var old := copies()
	if old.size() >= MAX_COPIES:
		(old[0] as Node).queue_free()
	var inv := get_tree().current_scene.get_node("Investigation") as Investigation
	inv.spawn_sheet({"title": who(peer).to_upper().left(18), "text": CAPTIONS[randi() % CAPTIONS.size()], "kind": "selfie", "stamp": "", "eid": "",
		"role": "Break Room copier", "pose": pick, "cos": Net.players[peer]["cosmetics"]}, station.to_global(Vector3(-0.42, 0.75, 0.1)), Vector3.ZERO)
	hub.host_score(peer, id(), 1.0, true)


func _down(peer: int) -> void:
	var p := Player.find(get_tree(), peer)
	if p and seat.occupant_id == peer:
		seat.host_interact(p)


func copies() -> Array:
	return get_tree().get_nodes_in_group("sheets").filter(func(n: Node) -> bool:
		return (n as Sheet).data.get("kind", "") == "selfie" and (n as Sheet).holder_id == 0 and not n.is_queued_for_deletion())


@rpc("authority", "call_local", "reliable")
func _c_scan() -> void:
	Sfx.play_at(station, "printer", -4.0)
	if glow:
		glow.visible = true
		glow.position.x = -0.3
		var tw := glow.create_tween()
		tw.tween_property(glow, "position:x", 0.3, SCAN_S)
		tw.tween_callback(func() -> void: glow.visible = false)


func host_drop(peer: int) -> void:
	seat.host_vacate(peer)


func host_stop() -> void:
	if seat.occupant_id != 0:
		_down(seat.occupant_id)
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		if (n as Sheet).data.get("kind", "") == "selfie":
			n.queue_free()  # the lobby's jokes don't belong in a case
