class_name InvestigationBoard
extends StaticBody3D
## Phase 4: the Investigation Board, the signature mechanic.
## P4-01: the host owns one list of pinned items, strings and notes and sends small deltas; a late
## joiner gets the whole board in one message. Clients only ever see what is pinned (all of it was
## printed, so it's already public). Contradiction pairs and key links stay on the host: clients only
## learn "this string is ?!" (never which side lies), and the key-link score at the end.
## Board space: x across (-W/2..W/2), y up (-H/2..H/2), measured on the cork's front face.

signal changed
signal cursor_moved(peer: int)
signal snapshot_ready(texture: Texture2D)

const W: float = 10.0
const H: float = 2.2
const DEPTH: float = 0.08
const ITEM_SCALE: float = 1.5
const ITEM_SIZE: Vector2 = Vector2(0.21, 0.297) * ITEM_SCALE
const NOTE_SIZE: Vector2 = Vector2(0.24, 0.22)
const MAX_NOTE_CHARS: int = 60
const MAX_ITEMS: int = 80
const STRING_TYPES: Array[String] = ["supports", "contradicts", "linked"]
const STRING_LABELS: Dictionary = {"supports": "Supports", "contradicts": "Contradicts", "linked": "Linked"}
const STRING_COLORS: Dictionary = {
	"supports": Color(0.82, 0.12, 0.12), "contradicts": Color(0.15, 0.35, 0.9), "linked": Color(0.95, 0.95, 0.92),
}
const STAMPS: Array[String] = ["open", "supported", "disproven"]
const STAMP_TEXT: Dictionary = {"open": "OPEN", "supported": "SUPPORTED", "disproven": "DISPROVEN"}
const TIMELINE_X: float = 1.67  # the right third of the board is the Timeline zone
const RULER_Y: float = -0.95
const REACH: float = 9.0  # how far from the board (beyond its half-width) a player may stand and still work on it

# --- replicated state (same on every peer) ---
var items: Dictionary = {}  # iid -> {"d": sheet data, "p": Vector2, "by": peer, "st": stamp}
var strings: Dictionary = {}  # sid -> {"a": iid, "b": iid, "t": type, "flag": bool}
var notes: Dictionary = {}  # nid -> {"on": iid | sid | "", "p": Vector2, "text": String, "by": peer}
var cursors: Dictionary = {}  # peer -> Vector2 (only peers in close-up)
var timeline: Dictionary = {}  # {"start": "HH:MM", "end": "HH:MM"} for the ruler, empty in the lobby
var doodle: bool = true  # lobby mode: free notes and string, wiped when a case starts

# --- host only ---
var _next: int = 1
var _case: Dictionary = {}

# --- visuals ---
var _root: Node3D
var _visuals: Dictionary = {}  # id -> Node3D
var _cursor_nodes: Dictionary = {}
var _ruler_labels: Array[Label3D] = []
var _clearing: bool = false


func _ready() -> void:
	add_to_group("board")
	_root = Node3D.new()
	_root.name = "Pins"
	_root.position = Vector3(0, 0, DEPTH / 2 + 0.004)
	add_child(_root)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		Net.player_added.connect(func(peer: int) -> void:
			if peer != 1:
				_c_full.rpc_id(peer, _state_for(peer)))
	Net.player_removed.connect(func(peer: int) -> void:
		cursors.erase(peer)
		_redraw_cursors())


func _office() -> Node:
	return get_tree().current_scene


func _director() -> Director:
	return _office().get_node_or_null("Director") as Director


func _inv() -> Investigation:
	return _office().get_node_or_null("Investigation") as Investigation


# --- interaction from the world ----------------------------------------------------------

func get_prompt(_player: Player) -> String:
	if _clearing:
		return ""
	return "[E] Work on the board" if Session.state in [Session.State.LOBBY, Session.State.INVESTIGATION, Session.State.RESULTS] else ""


func host_interact(player: Player) -> void:
	if not _may_touch(player.peer_id, false) and Session.state != Session.State.RESULTS:
		return
	_c_open.rpc_id(player.peer_id)


@rpc("authority", "call_local", "reliable")
func _c_open() -> void:
	var ui := _office().get_node_or_null("BoardUI")
	if ui:
		ui.call("open", self)


# --- coordinates ---------------------------------------------------------------------------

func to_world(p: Vector2, lift: float = 0.0) -> Vector3:
	return _root.global_transform * Vector3(p.x, p.y, lift)


func ray_to_board(from: Vector3, dir: Vector3) -> Variant:
	## Board-space point where a ray meets the cork, or null.
	var inv := _root.global_transform.affine_inverse()
	var o := inv * from
	var d := inv.basis * dir
	if absf(d.z) < 0.0001:
		return null
	var t := -o.z / d.z
	if t < 0.0:
		return null
	var hit := o + d * t
	return Vector2(hit.x, hit.y)


static func clamp_to_board(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, -W / 2 + ITEM_SIZE.x / 2, W / 2 - ITEM_SIZE.x / 2), clampf(p.y, -H / 2 + ITEM_SIZE.y / 2, H / 2 - ITEM_SIZE.y / 2))


func item_size(iid: String) -> Vector2:
	var it: Dictionary = items.get(iid, {})
	return NOTE_SIZE if str(it.get("d", {}).get("kind", "")) == "note" else ITEM_SIZE


func tack_point(iid: String) -> Vector2:
	var it: Dictionary = items[iid]
	return (it["p"] as Vector2) + Vector2(0, item_size(iid).y / 2 - 0.04)


func item_at(p: Vector2) -> String:
	## Topmost item under a board point (later ids draw on top).
	var best := ""
	var best_n := -1
	for iid: String in items:
		var it: Dictionary = items[iid]
		var r := Rect2((it["p"] as Vector2) - item_size(iid) / 2, item_size(iid))
		var n := iid.substr(1).to_int()
		if r.has_point(p) and n > best_n:
			best = iid
			best_n = n
	return best


func string_at(p: Vector2, tolerance: float = 0.05) -> String:
	for sid: String in strings:
		var s: Dictionary = strings[sid]
		if not (items.has(s["a"]) and items.has(s["b"])):
			continue
		var a := tack_point(s["a"])
		var b := tack_point(s["b"])
		var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
		if closest.distance_to(p) <= tolerance + 0.06 * _sag_at(a, b, closest):
			return sid
	return ""


func note_at(p: Vector2) -> String:
	for nid: String in notes:
		if Rect2(note_pos(nid) - NOTE_SIZE / 2, NOTE_SIZE).has_point(p):
			return nid
	return ""


func note_pos(nid: String) -> Vector2:
	var n: Dictionary = notes[nid]
	var on: String = n["on"]
	if items.has(on):
		return (items[on]["p"] as Vector2) + item_size(on) / 2 * Vector2(1, -1) + Vector2(-0.04, 0.06)
	if strings.has(on):
		var s: Dictionary = strings[on]
		if items.has(s["a"]) and items.has(s["b"]):
			return (tack_point(s["a"]) + tack_point(s["b"])) / 2 + Vector2(0, -0.18)
	return n["p"]


func _sag_at(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := a.distance_to(b)
	if ab < 0.001:
		return 0.0
	var t := clampf((p - a).dot(b - a) / (ab * ab), 0.0, 1.0)
	return 4.0 * t * (1.0 - t)


# --- host: case lifecycle ------------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	## Called by Investigation when a case starts: the lobby doodles go, the ruler is set.
	_case = case_data
	_reset_state()
	doodle = false
	timeline = case_data.get("timeline", {})
	_bcast(&"_c_full", [_state()])


func host_lobby() -> void:
	## Back at the office: everything falls off the board, then it's a doodle board again.
	_case = {}
	_c_clear.rpc()
	_reset_state()
	doodle = true
	timeline = {}


func _reset_state() -> void:
	items = {}
	strings = {}
	notes = {}
	_next = 1


func _state_for(peer: int) -> Dictionary:
	## P5-09: office ghosts see an empty board (pinned sheets are evidence).
	var d := _director()
	if d and d.is_ghost(peer):
		return {"items": {}, "strings": {}, "notes": {}, "timeline": {}, "doodle": false}
	return _state()


func _bcast(method: StringName, args: Array) -> void:
	## Every board change goes to every peer except office ghosts (the host applies it locally too).
	var d := _director()
	var peers: Array = [1] + Array(multiplayer.get_peers())
	for peer: int in peers:
		if d and d.is_ghost(peer):
			continue
		callv("rpc_id", [peer, method] + args)


func _state() -> Dictionary:
	return {"items": items, "strings": strings, "notes": notes, "timeline": timeline, "doodle": doodle}


func _id(prefix: String) -> String:
	var id := "%s%d" % [prefix, _next]
	_next += 1
	return id


func _may_touch(peer: int, check_distance: bool = true) -> bool:
	## Ghosts (late joiners without a role) can't touch the board mid-case.
	if _clearing or not Net.players.has(peer):
		return false
	match Session.state:
		Session.State.LOBBY:
			pass
		Session.State.INVESTIGATION:
			var d := _director()
			if d == null or (d.roles.get(peer, []) as Array).is_empty():
				return false
		_:
			return false
	if check_distance:
		var pl := Player.find(get_tree(), peer)
		if pl == null or pl.global_position.distance_to(global_position) > REACH + W / 2:
			return false
	return true


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


# --- host: requests (thin RPC wrappers over host_* so tests can act as any peer) -----------

@rpc("any_peer", "call_local", "reliable")
func request_pin(sheet_name: String, p: Vector2) -> void:
	if multiplayer.is_server():
		host_pin(_sender(), sheet_name, p)


func host_pin(peer: int, sheet_name: String, p: Vector2) -> String:
	## P4-03: the held sheet leaves the player's hands and is tacked to the board.
	if not _may_touch(peer) or items.size() >= MAX_ITEMS:
		return ""
	var sheet := _office().get_node_or_null("Sheets/" + sheet_name) as Sheet
	if sheet == null or sheet.holder_id != peer:
		return ""
	var d: Dictionary = sheet.data.duplicate()
	for k: String in ["name", "pos", "vel"]:
		d.erase(k)
	sheet.holder_id = 0
	sheet.queue_free()
	Activity.note(self, peer, "pin")
	return _add_item(peer, d, p)


func _add_item(peer: int, d: Dictionary, p: Vector2) -> String:
	var iid := _id("i")
	items[iid] = {"d": d, "p": _snap(d, clamp_to_board(p)), "by": peer, "st": "open" if str(d.get("kind", "")) == "theory" else ""}
	_bcast(&"_c_item", [iid, items[iid], true])
	return iid


@rpc("any_peer", "call_local", "reliable")
func request_move(iid: String, p: Vector2, final: bool) -> void:
	if multiplayer.is_server():
		host_move(_sender(), iid, p, final)


func host_move(peer: int, iid: String, p: Vector2, final: bool) -> bool:
	if not _may_touch(peer) or not items.has(iid):
		return false
	var it: Dictionary = items[iid]
	it["p"] = _snap(it["d"], clamp_to_board(p)) if final else clamp_to_board(p)
	it["v"] = int(it.get("v", 0)) + 1  # version: a late unreliable move never undoes a newer one
	if final:
		_bcast(&"_c_move", [iid, it["p"], it["v"]])
		Activity.note(self, peer, "arrange")
	else:
		_bcast(&"_c_move_fast", [iid, it["p"], it["v"]])
	return true


func _snap(d: Dictionary, p: Vector2) -> Vector2:
	## P4-06: a timestamped item dropped in the Timeline zone lines up with its time on the ruler.
	if timeline.is_empty() or p.x < TIMELINE_X or str(d.get("stamp", "")) == "":
		return p
	var x: Variant = time_to_x(str(d["stamp"]))
	if x == null:
		return p
	return Vector2(float(x), RULER_Y + 0.06 + ITEM_SIZE.y / 2)


func time_to_x(stamp: String) -> Variant:
	var t := _minutes(stamp)
	var a := _minutes(str(timeline.get("start", "")))
	var b := _minutes(str(timeline.get("end", "")))
	if t < 0 or a < 0 or b < 0:
		return null
	if b <= a:
		b += 24 * 60
	if t < a:
		t += 24 * 60  # a window past midnight (20:00 to 01:00)
	if t > b:
		return null
	var x0 := TIMELINE_X + ITEM_SIZE.x / 2
	var x1 := W / 2 - ITEM_SIZE.x / 2
	return lerpf(x0, x1, float(t - a) / float(b - a))


static func _minutes(s: String) -> int:
	var m := RegEx.create_from_string("(\\d{1,2}):(\\d{2})").search(s)
	if m == null:
		return -1
	return m.get_string(1).to_int() * 60 + m.get_string(2).to_int()


@rpc("any_peer", "call_local", "reliable")
func request_unpin(iid: String) -> void:
	if multiplayer.is_server():
		host_unpin(_sender(), iid)


func host_unpin(peer: int, iid: String) -> bool:
	## Right-click: the item comes off the board into your hands (a free note just comes off).
	if not _may_touch(peer) or not items.has(iid):
		return false
	var it: Dictionary = items[iid]
	var kind := str(it["d"].get("kind", ""))
	var pl := Player.find(get_tree(), peer)
	if kind != "note":
		if pl == null or pl.is_holding() or Session.state != Session.State.INVESTIGATION:
			return false
		var inv := _inv()
		inv.spawn_sheet(it["d"], pl.hold_point.global_position, Vector3.ZERO)
		var s := Sheet.find_last(get_tree())
		if s:
			s.holder_id = peer
	_remove_item(iid)
	return true


func _remove_item(iid: String) -> void:
	items.erase(iid)
	for sid: String in strings.keys():
		if strings[sid]["a"] == iid or strings[sid]["b"] == iid:
			_remove_string(sid)
	for nid: String in notes.keys():
		if notes[nid]["on"] == iid:
			notes.erase(nid)
			_bcast(&"_c_remove", ["note", nid])
	_bcast(&"_c_remove", ["item", iid])


func _remove_string(sid: String) -> void:
	strings.erase(sid)
	for nid: String in notes.keys():
		if notes[nid]["on"] == sid:
			notes.erase(nid)
			_bcast(&"_c_remove", ["note", nid])
	_bcast(&"_c_remove", ["string", sid])


@rpc("any_peer", "call_local", "reliable")
func request_string(a: String, b: String, type: String) -> void:
	if multiplayer.is_server():
		host_string(_sender(), a, b, type)


func host_string(peer: int, a: String, b: String, type: String) -> String:
	## P4-04 + P4-07: run string between two pinned items; the host checks the hidden pairs.
	if not _may_touch(peer) or a == b or not items.has(a) or not items.has(b) or not (type in STRING_TYPES):
		return ""
	for sid: String in strings:
		var s: Dictionary = strings[sid]
		if (s["a"] == a and s["b"] == b) or (s["a"] == b and s["b"] == a):
			s["t"] = type  # re-stringing the same pair just changes its type
			_bcast(&"_c_string", [sid, s])
			return sid
	var sid := _id("s")
	Activity.note(self, peer, "string")
	strings[sid] = {"a": a, "b": b, "t": type, "flag": _is_contradiction(a, b), "by": peer}
	_bcast(&"_c_string", [sid, strings[sid]])
	return sid


func _is_contradiction(a: String, b: String) -> bool:
	if _case.is_empty() or int(_case.get("difficulty", 1)) >= 3:
		return false  # 3-star cases make the team spot it themselves
	var ea := str(items[a]["d"].get("eid", ""))
	var eb := str(items[b]["d"].get("eid", ""))
	if ea == "" or eb == "":
		return false
	for pair: Dictionary in _case.get("contradictions", []):
		if (pair["a"] == ea and pair["b"] == eb) or (pair["a"] == eb and pair["b"] == ea):
			return true
	return false


@rpc("any_peer", "call_local", "reliable")
func request_cut(sid: String) -> void:
	if multiplayer.is_server() and _may_touch(_sender()) and strings.has(sid):
		_remove_string(sid)


@rpc("any_peer", "call_local", "reliable")
func request_note(on: String, p: Vector2, text: String) -> void:
	if multiplayer.is_server():
		host_note(_sender(), on, p, text)


func host_note(peer: int, on: String, p: Vector2, text: String) -> String:
	## P4-05: a sticky note on an item or string, or (with nothing under it) a free note card.
	text = text.strip_edges().replace("[", "(").replace("]", ")").substr(0, MAX_NOTE_CHARS)
	if not _may_touch(peer) or text.is_empty():
		return ""
	Activity.note(self, peer, "note")
	if on == "":
		return _add_item(peer, {"title": "", "text": text, "kind": "note", "stamp": "", "eid": "", "role": ""}, p)
	if not (items.has(on) or strings.has(on)):
		return ""
	for nid: String in notes:
		if notes[nid]["on"] == on:  # one note per thing: writing again replaces it
			notes[nid]["text"] = text
			_bcast(&"_c_note", [nid, notes[nid]])
			return nid
	var nid := _id("n")
	notes[nid] = {"on": on, "p": p, "text": text, "by": peer}
	_bcast(&"_c_note", [nid, notes[nid]])
	return nid


@rpc("any_peer", "call_local", "reliable")
func request_remove_note(nid: String) -> void:
	if multiplayer.is_server() and _may_touch(_sender()) and notes.has(nid):
		notes.erase(nid)
		_bcast(&"_c_remove", ["note", nid])


@rpc("any_peer", "call_local", "reliable")
func request_stamp(iid: String, status: String) -> void:
	if multiplayer.is_server():
		host_stamp(_sender(), iid, status)


func host_stamp(peer: int, iid: String, status: String) -> bool:
	## P4-08: only the Lead stamps theory cards.
	if not _may_touch(peer) or not items.has(iid) or not (status in STAMPS):
		return false
	if str(items[iid]["d"].get("kind", "")) != "theory":
		return false
	var d := _director()
	if d == null or not (Roles.LEAD in d.roles.get(peer, [])):
		return false
	items[iid]["st"] = status
	Activity.note(self, peer, "mark")
	_bcast(&"_c_item", [iid, items[iid], false])
	return true


@rpc("any_peer", "call_remote", "unreliable_ordered")
func send_cursor(p: Vector2, on: bool) -> void:
	## P4-02: hand cursors, relayed by the host to everyone else (cosmetic, so unreliable).
	if not multiplayer.is_server():
		return
	var peer := _sender()
	if not Net.players.has(peer):
		return
	_c_cursor.rpc(peer, p, on)


func host_cursor(p: Vector2, on: bool) -> void:
	_c_cursor.rpc(1, p, on)


## P4-09: key links found = a string of the right type between the two listed items (either direction).
func key_links_found() -> int:
	var found := 0
	for k: Dictionary in _case.get("key_links", []):
		for sid: String in strings:
			var s: Dictionary = strings[sid]
			if s["t"] != k["type"] or not (items.has(s["a"]) and items.has(s["b"])):
				continue
			var ea := str(items[s["a"]]["d"].get("eid", ""))
			var eb := str(items[s["b"]]["d"].get("eid", ""))
			if (ea == k["a"] and eb == k["b"]) or (ea == k["b"] and eb == k["a"]):
				found += 1
				break
	return found


func state_hash() -> int:
	## For the concurrency test: identical boards hash the same on every peer.
	var parts: Array = []
	var ids: Array = items.keys()
	ids.sort()
	for iid: String in ids:
		var p: Vector2 = items[iid]["p"]
		parts.append("%s:%.3f,%.3f:%s" % [iid, p.x, p.y, items[iid]["st"]])
	ids = strings.keys()
	ids.sort()
	for sid: String in ids:
		parts.append("%s:%s-%s:%s:%s" % [sid, strings[sid]["a"], strings[sid]["b"], strings[sid]["t"], strings[sid]["flag"]])
	ids = notes.keys()
	ids.sort()
	for nid: String in ids:
		parts.append("%s:%s:%s" % [nid, notes[nid]["on"], notes[nid]["text"]])
	return "|".join(parts).hash()


# --- host -> clients -----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_full(state: Dictionary) -> void:
	items = state["items"]
	strings = state["strings"]
	notes = state["notes"]
	timeline = state["timeline"]
	doodle = state["doodle"]
	_rebuild()


@rpc("authority", "call_local", "reliable")
func _c_item(iid: String, it: Dictionary, fresh: bool) -> void:
	var old_st := str(items[iid].get("st", "")) if items.has(iid) else ""
	items[iid] = it
	_draw_item(iid, fresh)
	var new_st := str(it.get("st", ""))
	if not fresh and new_st != old_st and new_st != "" and _visuals.has(iid):
		Sfx.play_at(_visuals[iid] as Node3D, "stamp", -2.0, 10.0)
	_redraw_strings_for(iid)
	_redraw_notes()
	changed.emit()


@rpc("authority", "call_local", "unreliable_ordered")
func _c_move_fast(iid: String, p: Vector2, v: int) -> void:
	if items.has(iid) and v >= int(items[iid].get("v", 0)):
		items[iid]["p"] = p
		items[iid]["v"] = v
		_place_item(iid)


@rpc("authority", "call_local", "reliable")
func _c_move(iid: String, p: Vector2, v: int) -> void:
	if not items.has(iid) or v < int(items[iid].get("v", 0)):
		return
	items[iid]["p"] = p
	items[iid]["v"] = v
	_place_item(iid)
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_string(sid: String, s: Dictionary) -> void:
	var was_flagged: bool = _visuals.has(sid) and (_visuals[sid] as Node).has_node("Flag")
	var is_new := not strings.has(sid)
	strings[sid] = s
	_draw_string(sid)
	if is_new and _visuals.has(s["a"]):
		Sfx.play_at(_visuals[s["a"]] as Node3D, "twang", -6.0, 10.0, randf_range(0.9, 1.15))
	if s["flag"] and not was_flagged:
		_pop_tacks(s)
	_redraw_notes()
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_note(nid: String, n: Dictionary) -> void:
	if not notes.has(nid) and is_inside_tree():
		Sfx.play_at(self, "note", -8.0, 10.0)
	notes[nid] = n
	_redraw_notes()
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_remove(kind: String, id: String) -> void:
	if kind == "item" and _visuals.has(id):
		Sfx.play_at(_visuals[id] as Node3D, "paper", -6.0, 10.0)
	match kind:
		"item":
			items.erase(id)
		"string":
			strings.erase(id)
		"note":
			notes.erase(id)
	if _visuals.has(id):
		(_visuals[id] as Node).queue_free()
		_visuals.erase(id)
	if kind == "item":
		for sid: String in strings.keys():
			if strings[sid]["a"] == id or strings[sid]["b"] == id:
				strings.erase(sid)
				if _visuals.has(sid):
					(_visuals[sid] as Node).queue_free()
					_visuals.erase(sid)
	_redraw_notes()
	changed.emit()


@rpc("authority", "call_local", "unreliable_ordered")
func _c_cursor(peer: int, p: Vector2, on: bool) -> void:
	if on:
		cursors[peer] = p
	else:
		cursors.erase(peer)
	_redraw_cursors()
	cursor_moved.emit(peer)


@rpc("authority", "call_local", "reliable")
func _c_clear() -> void:
	## P4-11: everything falls off the board, then the cork is bare again.
	_clearing = true
	var falling: Array = _visuals.values()
	_visuals = {}
	items = {}
	strings = {}
	notes = {}
	timeline = {}
	_build_ruler()
	var rng := RandomNumberGenerator.new()
	for n: Node3D in falling:
		if not is_instance_valid(n):
			continue
		var tw := n.create_tween().set_parallel()
		var delay := rng.randf_range(0.0, 0.5)
		tw.tween_property(n, "position:y", n.position.y - 2.4 - rng.randf_range(0, 0.4), 0.9).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "rotation:z", rng.randf_range(-1.2, 1.2), 0.9).set_delay(delay)
		tw.tween_property(n, "position:z", n.position.z + 0.25, 0.9).set_delay(delay)
		tw.chain().tween_callback(n.queue_free)
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		_clearing = false
		changed.emit())
	changed.emit()


# --- visuals ---------------------------------------------------------------------------------

func _rebuild() -> void:
	for n: Node in _visuals.values():
		if is_instance_valid(n):
			n.queue_free()
	_visuals = {}
	for iid: String in items:
		_draw_item(iid, false)
	for sid: String in strings:
		_draw_string(sid)
	_redraw_notes()
	_build_ruler()
	changed.emit()


func _build_ruler() -> void:
	for l: Label3D in _ruler_labels:
		l.queue_free()
	_ruler_labels = []
	if timeline.is_empty():
		return
	var a := _minutes(str(timeline["start"]))
	var b := _minutes(str(timeline["end"]))
	if a < 0 or b < 0:
		return
	if b <= a:
		b += 24 * 60
	var steps := 4
	for i: int in steps + 1:
		var m := a + (b - a) * i / steps
		var label := "%02d:%02d" % [(m / 60) % 24, m % 60]
		var l := Label3D.new()
		l.text = "|\n" + label
		l.font_size = 30
		l.pixel_size = 0.004
		l.outline_size = 0
		l.modulate = Palette.COLORS["charcoal"]
		l.position = Vector3(float(time_to_x(label)), RULER_Y - 0.06, 0.002)
		_root.add_child(l)
		_ruler_labels.append(l)


func _draw_item(iid: String, fresh: bool) -> void:
	var it: Dictionary = items[iid]
	var d: Dictionary = it["d"]
	var node: Node3D = _visuals.get(iid)
	var is_note := str(d.get("kind", "")) == "note"
	var size := NOTE_SIZE if is_note else ITEM_SIZE
	if node == null:
		node = Node3D.new()
		node.name = iid
		var quad := MeshInstance3D.new()
		quad.name = "Paper"
		var qm := QuadMesh.new()
		qm.size = size
		quad.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.92, 0.45) if is_note else Color(0.98, 0.97, 0.93)
		mat.roughness = 0.95
		quad.material_override = mat
		quad.position.z = 0.002 + iid.substr(1).to_int() * 0.0004
		node.add_child(quad)
		var tack := MeshInstance3D.new()
		tack.name = "Tack"
		var sm := SphereMesh.new()
		sm.radius = 0.022
		sm.height = 0.03
		tack.mesh = sm
		var tm := StandardMaterial3D.new()
		tm.albedo_color = Palette.player_color(Net.color_index(int(it.get("by", 1))))
		tack.material_override = tm
		tack.position = Vector3(0, size.y / 2 - 0.04, 0.02)
		node.add_child(tack)
		var text := Label3D.new()
		text.name = "Text"
		text.font_size = 22
		text.pixel_size = 0.0015
		text.outline_size = 0
		text.width = (size.x - 0.03) / 0.0015
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.modulate = UiKit.INK
		text.position.z = quad.position.z + 0.001
		node.add_child(text)
		var stamp := Label3D.new()
		stamp.name = "Stamp"
		stamp.font_size = 30
		stamp.pixel_size = 0.0022
		stamp.outline_size = 0
		stamp.rotation.z = 0.35
		stamp.position = Vector3(0, -0.05, quad.position.z + 0.002)
		node.add_child(stamp)
		_root.add_child(node)
		_visuals[iid] = node
		if is_note:
			text.text = str(d.get("text", ""))
		elif DisplayServer.get_name() != "headless":
			_texture_item.call_deferred(iid, quad)
			text.text = ""
		else:
			text.text = str(d.get("title", ""))
		if fresh:
			_thunk(node)
	_place_item(iid)
	var stamp_label := node.get_node("Stamp") as Label3D
	var st := str(it.get("st", ""))
	if st != "":
		stamp_label.text = "%s\n▲%d ▼%d" % [STAMP_TEXT[st], _theory_count(iid, "supports"), _theory_count(iid, "contradicts")]
		stamp_label.modulate = {"open": Color(0.3, 0.3, 0.35), "supported": Color(0.1, 0.55, 0.2), "disproven": Color(0.8, 0.1, 0.1)}[st]
	else:
		stamp_label.text = ""


func _theory_count(iid: String, type: String) -> int:
	var n := 0
	for s: Dictionary in strings.values():
		if s["t"] == type and (s["a"] == iid or s["b"] == iid):
			n += 1
	return n


func _texture_item(iid: String, quad: MeshInstance3D) -> void:
	if not items.has(iid):
		return
	var tex := await SheetRenderer.render(self, items[iid]["d"])
	if tex and is_instance_valid(quad):
		var mat := quad.material_override as StandardMaterial3D
		mat.albedo_texture = tex
		mat.albedo_color = Color.WHITE


func _place_item(iid: String) -> void:
	var node: Node3D = _visuals.get(iid)
	if node == null:
		return
	var p: Vector2 = items[iid]["p"]
	node.position = Vector3(p.x, p.y, 0.0)
	_redraw_strings_for(iid)
	_redraw_notes()


func _thunk(node: Node3D) -> void:
	## "Thunk": a squash on the paper, a tack push and the P6-08 thunk.
	Sfx.play_at(node, "thunk", -3.0, 10.0, randf_range(0.92, 1.08))
	var paper := node.get_node("Paper") as Node3D
	var tack := node.get_node("Tack") as Node3D
	paper.scale = Vector3(1.12, 0.86, 1)
	var tw := node.create_tween().set_parallel()
	tw.tween_property(paper, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var z := tack.position.z
	tack.position.z = z + 0.12
	tw.tween_property(tack, "position:z", z, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _redraw_strings_for(iid: String) -> void:
	for sid: String in strings:
		if strings[sid]["a"] == iid or strings[sid]["b"] == iid:
			_draw_string(sid)
	# Theory counts change when strings change.
	for other: String in items:
		if str(items[other].get("st", "")) != "" and _visuals.has(other):
			var st := str(items[other]["st"])
			(_visuals[other].get_node("Stamp") as Label3D).text = "%s\n▲%d ▼%d" % [STAMP_TEXT[st], _theory_count(other, "supports"), _theory_count(other, "contradicts")]


func _draw_string(sid: String) -> void:
	## Sagging rope made of short cylinders; "contradicts" zig-zags; flagged strings get a "?!" badge.
	if _visuals.has(sid):
		(_visuals[sid] as Node).free()
		_visuals.erase(sid)
	var s: Dictionary = strings[sid]
	if not (items.has(s["a"]) and items.has(s["b"])):
		return
	var a := tack_point(s["a"])
	var b := tack_point(s["b"])
	var node := Node3D.new()
	node.name = sid
	var mat := StandardMaterial3D.new()
	mat.albedo_color = STRING_COLORS[s["t"]]
	mat.roughness = 0.8
	var pts: Array[Vector3] = []
	var segs := 14
	var sag := minf(0.25, a.distance_to(b) * 0.08)
	var perp := (b - a).orthogonal().normalized()
	for i: int in segs + 1:
		var t := float(i) / segs
		var p := a.lerp(b, t) + Vector2(0, -sag * 4.0 * t * (1.0 - t))
		if s["t"] == "contradicts" and i > 0 and i < segs:
			p += perp * (0.025 if i % 2 == 0 else -0.025)
		pts.append(Vector3(p.x, p.y, 0.03 + 0.02 * 4.0 * t * (1.0 - t)))
	for i: int in segs:
		var seg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.006
		cm.bottom_radius = 0.006
		cm.radial_segments = 5
		cm.rings = 1
		cm.height = pts[i].distance_to(pts[i + 1])
		seg.mesh = cm
		seg.material_override = mat
		var mid := (pts[i] + pts[i + 1]) / 2
		var dir := (pts[i + 1] - pts[i]).normalized()
		var bs := Basis()
		bs.y = dir
		bs.x = dir.cross(Vector3.BACK).normalized() if absf(dir.dot(Vector3.BACK)) < 0.99 else Vector3.RIGHT
		bs.z = bs.x.cross(bs.y)
		seg.transform = Transform3D(bs, mid)
		node.add_child(seg)
	if s.get("flag", false):
		var badge := Label3D.new()
		badge.name = "Flag"
		badge.text = "?!"
		badge.font_size = 96
		badge.pixel_size = 0.004
		badge.outline_size = 16
		badge.modulate = Color(1.0, 0.85, 0.1)
		var mid := a.lerp(b, 0.5) + Vector2(0, -sag + 0.12)
		badge.position = Vector3(mid.x, mid.y, 0.08)
		node.add_child(badge)
	_root.add_child(node)
	_visuals[sid] = node


func _pop_tacks(s: Dictionary) -> void:
	## P4-07: the string's tacks pop and glow yellow for everyone.
	for iid: String in [s["a"], s["b"]]:
		var n: Node3D = _visuals.get(iid)
		if n == null:
			continue
		var tack := n.get_node("Tack") as MeshInstance3D
		var m := (tack.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.albedo_color = Color(1.0, 0.85, 0.1)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.8, 0.1)
		m.emission_energy_multiplier = 2.0
		tack.material_override = m
		var z := tack.position.z
		var tw := tack.create_tween()
		tw.tween_property(tack, "position:z", z + 0.08, 0.12)
		tw.tween_property(tack, "position:z", z, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _redraw_notes() -> void:
	for nid: String in notes:
		var node: Node3D = _visuals.get(nid)
		if node == null:
			node = Node3D.new()
			node.name = nid
			var quad := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = NOTE_SIZE
			quad.mesh = qm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.92, 0.45)
			quad.material_override = mat
			quad.position.z = 0.06
			node.add_child(quad)
			var l := Label3D.new()
			l.name = "Text"
			l.font_size = 22
			l.pixel_size = 0.0015
			l.outline_size = 0
			l.width = (NOTE_SIZE.x - 0.03) / 0.0015
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.modulate = UiKit.INK
			l.position.z = 0.061
			node.add_child(l)
			_root.add_child(node)
			_visuals[nid] = node
		(node.get_node("Text") as Label3D).text = str(notes[nid]["text"])
		var p := note_pos(nid)
		node.position = Vector3(p.x, p.y, 0.0)
		node.rotation.z = 0.06 if nid.substr(1).to_int() % 2 == 0 else -0.05


func _redraw_cursors() -> void:
	var me := multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	for peer: int in _cursor_nodes.keys():
		if not cursors.has(peer) or peer == me:
			(_cursor_nodes[peer] as Node).queue_free()
			_cursor_nodes.erase(peer)
	for peer: int in cursors:
		if peer == me:
			continue
		var node: Node3D = _cursor_nodes.get(peer)
		if node == null:
			node = Node3D.new()
			var hand := Label3D.new()
			hand.text = "✋"
			hand.font_size = 96
			hand.pixel_size = 0.0025
			hand.outline_size = 14
			hand.modulate = Palette.player_color(Net.color_index(peer))
			node.add_child(hand)
			var name_tag := Label3D.new()
			name_tag.text = Net.display_name(peer)
			name_tag.font_size = 32
			name_tag.pixel_size = 0.0025
			name_tag.outline_size = 8
			name_tag.position = Vector3(0, -0.11, 0)
			name_tag.modulate = Palette.player_color(Net.color_index(peer))
			node.add_child(name_tag)
			_root.add_child(node)
			_cursor_nodes[peer] = node
		var p: Vector2 = cursors[peer]
		node.position = Vector3(p.x, p.y, 0.12)


# --- P4-10: snapshot ---------------------------------------------------------------------------

func take_snapshot() -> Texture2D:
	## Renders the board through an orthographic camera into an image (results + Case Wall).
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = Vector2i(1000, 220)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = H + 0.1
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	vp.add_child(cam)
	add_child(vp)
	cam.global_transform = Transform3D(global_transform.basis, to_world(Vector2.ZERO, 3.0))
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	var tex := ImageTexture.create_from_image(img)
	snapshot_ready.emit(tex)
	return tex
