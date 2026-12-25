class_name InvestigationBoard
extends StaticBody3D
## Phase 4: the Investigation Board, the signature mechanic.
## P4-01: the host owns one list of pinned items, strings and notes and sends small deltas; a late
## joiner gets the whole board in one message. Clients only ever see what is pinned (all of it was
## printed, so it's already public). Contradiction pairs and key links stay on the host: nobody is told that
## two things don't fit, and the key-link score comes at the end.
## P29-13: every pinned thing is one object with a few big words on it (BoardPiece). No stamps, badges or name
## tapes: the tack is in the colour of whoever pinned it, and pointing at a thing says the rest.
## Board space: x across (-W/2..W/2), y up (-H/2..H/2), measured on the cork's front face.

signal changed
signal slots_changed
signal cursor_moved(peer: int)
signal snapshot_ready(texture: Texture2D)

const W: float = 10.0
const EXTRA_BOTTOM: float = -0.6  # P21-06: the added piece hangs over the credenza, so it stops higher up
const H: float = 2.2
const DEPTH: float = 0.08
const ITEM_SIZE: Vector2 = Vector2(0.56, 0.64)
const NOTE_SIZE: Vector2 = Vector2(0.36, 0.34)
const MAX_NOTE_CHARS: int = 60
const MAX_ITEMS: int = 80
## P29-13: four balls of twine. A new string is plain white; the three colours say what it means (Rule of Three).
const PLAIN: String = "plain"
const STRING_TYPES: Array[String] = ["contradicts", "linked", "supports"]
const STRING_LABELS: Dictionary = {"plain": "Not sure yet", "contradicts": "Clashes", "linked": "Linked", "supports": "Backs it up"}
## Dark red, mid blue, light green, white: they also differ in brightness, and red is the only one pulled tight.
const STRING_COLORS: Dictionary = {
	"plain": Color(0.97, 0.96, 0.92), "contradicts": Color(0.76, 0.10, 0.12), "linked": Color(0.16, 0.42, 0.86), "supports": Color(0.36, 0.78, 0.36),
}
const STICKY: Color = Color(0.985, 0.87, 0.42)
## P15-03: the WHO / HOW / WHY theory slots along the bottom of the EVIDENCE zone (board space).
const SLOTS: Array[String] = ["who", "how", "why"]
const SLOT_SIZE: Vector2 = Vector2(1.06, 0.66)
const SLOT_Y: float = -0.76
## P27-01: the six sections. Only guides: anything can go anywhere, and just the ruler, the three theory patches and the
## NOT TRUE patch do something with what lands on them.
const FOLD_Y: float = -0.25  # between the big sections and the small ones under them
const SECTIONS: Dictionary = {
	"SUSPECTS": Rect2(-5.0, FOLD_Y, 2.21, 1.35), "EVIDENCE": Rect2(-2.79, FOLD_Y, 4.46, 1.35), "TIMELINE": Rect2(1.67, -1.1, 3.33, 2.2),
	"LOCATIONS": Rect2(-5.0, -1.1, 1.1, 0.85), "MOTIVE": Rect2(-3.9, -1.1, 1.11, 0.85), "THEORIES": Rect2(-2.79, -1.1, 4.46, 0.85),
}
## P27-02: what the team doesn't believe hangs here, up to three things (Rule of Three), and goes grey.
const DOUBT: Rect2 = Rect2(-2.75, SLOT_Y - SLOT_SIZE.y / 2, SLOT_SIZE.x, SLOT_SIZE.y)
## P33-19: how many things go into each of WHO, HOW and WHY. Harder drawers have more (`slots` in data/case_tiers.json).
## Three of each need the room of the MOTIVE corner too: the WHY slots do its job.
const SLOT_WIDE: Array[float] = [1.06, 1.10, 1.45]
const SLOT_LEFT: Array[float] = [-1.64, -1.69, -2.77]
const DOUBTS: int = 3
const TIMELINE_X: float = 1.67  # the right third of the board is the Timeline zone
const RULER_Y: float = -0.95
const TACK_DOWN: float = 0.018  # the tack goes through the very top edge, clear of the words
const HEADER_Y: float = 0.87  # pinned things stay below the zone names
const TACK_GRAB: float = 0.07  # how close to a tack counts as on it
const STACK: int = 3  # P24-07: sheets one tack will go through
const STACK_STEP: Vector2 = Vector2(0.05, -0.05)
const REACH: float = 9.0  # how far from the board (beyond its half-width) a player may stand and still work on it

## P21-06: how much cork the agency's reputation has added at the west end (0 = not yet). Set by OfficeGrowth on every
## peer, only in the lobby.
static var extra: float = 0.0
static var seats: int = 1  # P33-19

# --- replicated state (same on every peer) ---
## P15-01: everything also carries "nm" (the submitter's name) and "c" (their cursor colour index), stored at
## creation so it survives the player leaving.
## P24-07: "w" is the item whose tack this one hangs on too (it has none of its own), "o" how far it sits from that item.
var items: Dictionary = {}  # iid -> {"d": sheet data, "p": Vector2, "by": peer, "nm", "c"}
var strings: Dictionary = {}  # sid -> {"a": iid, "b": iid, "t": type, "by", "nm", "c"}
var notes: Dictionary = {}  # nid -> {"on": iid | sid | "", "p": Vector2, "text": String, "by": peer, "nm", "c"}
var cursors: Dictionary = {}  # peer -> Vector2 (only peers in close-up)
var timeline: Dictionary = {}  # {"start": "HH:MM", "end": "HH:MM"} for the ruler, empty in the lobby
var doodle: bool = true  # lobby mode: free notes and string, wiped when a case starts

# --- host only ---
var _next: int = 1
var _case: Dictionary = {}
var _undo: Dictionary = {}  # P15-07: peer -> their last undoable action
var _drag_from: Dictionary = {}  # peer -> {"iid", "p"} where their current drag started
var _drag_done: Dictionary = {}  # peer -> the last request_drag that counts for nothing any more

# --- visuals ---
var _root: Node3D
var _visuals: Dictionary = {}  # id -> Node3D
var _cursor_nodes: Dictionary = {}
const MOVE_HZ: float = 20.0  # how often a dragged card tells the host where it is
const GLIDE: float = 12.0  # P16-09: how fast a moved card or a hand catches up with the last word on it (per second)
var _shown: Dictionary = {}  # iid -> Vector2, where a card that is on the move is drawn; items[iid]["p"] is where it belongs
var _paths: Dictionary = {}  # iid -> NetSmooth, a drag by somebody else that we are playing back
var _own: String = ""  # the card in our own hand
var _drag_n: int = 0  # our clock at the last drag message
var _drag_sent_ms: int = 0
var _own_until_ms: int = 0  # let go; waiting for the host until then
var _ruler_labels: Array[Label3D] = []
var _clearing: bool = false
var _built_seats: int = 0
var _highlight: Node3D = null  # P15-08: "find on board" marker


func _ready() -> void:
	add_to_group("board")
	_root = Node3D.new()
	_root.name = "Pins"
	_root.position = Vector3(0, 0, DEPTH / 2 + 0.004)
	add_child(_root)
	_build_slots()
	changed.connect(_retone)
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
	var x := clampf(p.x, -W / 2 - extra + ITEM_SIZE.x / 2, W / 2 - ITEM_SIZE.x / 2)
	var low := (EXTRA_BOTTOM if x < -W / 2 + ITEM_SIZE.x / 2 else -H / 2) + ITEM_SIZE.y / 2
	return Vector2(x, clampf(p.y, low, HEADER_Y - ITEM_SIZE.y / 2))


func item_size(iid: String) -> Vector2:
	var it: Dictionary = items.get(iid, {})
	return NOTE_SIZE if str(it.get("d", {}).get("kind", "")) == "note" else ITEM_SIZE


func tack_point(iid: String) -> Vector2:
	iid = root_of(iid)
	var it: Dictionary = items[iid]
	return (it["p"] as Vector2) + Vector2(0, item_size(iid).y / 2 - TACK_DOWN)


## P24-07: the item that has the tack.
func root_of(iid: String) -> String:
	return str(items[iid].get("w", iid)) if items.has(iid) else iid


## Everything hanging on the same tack, the one with the tack first.
func stack_of(iid: String) -> Array[String]:
	var root := root_of(iid)
	var out: Array[String] = [root]
	for other: String in items:
		if other != root and str(items[other].get("w", "")) == root:
			out.append(other)
	return out


func _follow(root: String) -> void:
	for m: String in stack_of(root).slice(1):
		items[m]["p"] = (items[root]["p"] as Vector2) + (items[m]["o"] as Vector2)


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
		return (items[on]["p"] as Vector2) + item_size(on) / 2 * Vector2(1, -1) + Vector2(0.10, -0.02)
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
	seats = int(CaseTiers.of(int(case_data["difficulty"]))["slots"])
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
	_undo = {}
	_drag_from = {}
	_next = 1


func _state_for(peer: int) -> Dictionary:
	## P5-09: office ghosts see an empty board (pinned sheets are evidence).
	var d := _director()
	if d and d.is_ghost(peer):
		return {"items": {}, "strings": {}, "notes": {}, "timeline": {}, "doodle": false, "seats": seats}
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
	return {"items": items, "strings": strings, "notes": notes, "timeline": timeline, "doodle": doodle, "seats": seats}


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
	var iid := _add_item(peer, d, p)
	_pin_through(iid, p)
	_say_why(peer, d, p, items[iid]["p"])
	var inv := _inv()
	if inv:
		inv.host_pinned(str(d.get("eid", "")), Net.display_name(peer))  # P24-06
	if (items[iid]["p"] as Vector2).x > TIMELINE_X:
		Activity.tally(self, peer, "timeline")
	_remember(peer, {"k": "pin", "iid": iid})
	return iid


## P24-07: pushed in where there is a tack already: now that tack goes through both.
func _pin_through(iid: String, p: Vector2) -> void:
	if in_doubt(p) or slot_at(p) != "":
		return  # P27-02: that patch has its own three seats
	for other: String in items:
		if other == iid or items[other].has("w") or str(items[other]["d"].get("kind", "")) == "note" or tack_point(other).distance_to(p) > TACK_GRAB:
			continue
		var n := stack_of(other).size()
		if n < STACK:
			items[iid]["w"] = other
			items[iid]["o"] = STACK_STEP * n
			_follow(other)
			_bcast(&"_c_item", [iid, items[iid]])
		return


@rpc("any_peer", "call_local", "reliable")
func request_split(iid: String) -> void:
	if multiplayer.is_server():
		host_split(_sender(), iid)


## P24-07: the top sheet comes off somebody else's tack and gets its own, right beside it. Nothing is lost.
func host_split(peer: int, iid: String) -> String:
	if not _may_touch(peer) or not items.has(iid) or stack_of(iid).size() < 2:
		return ""
	var stack := stack_of(iid)
	var top: String = stack.back()
	var root := stack[0]
	var it: Dictionary = items[top]
	var was := {"k": "split", "iid": top, "w": root, "o": it["o"]}
	it.erase("w")
	it.erase("o")
	var at: Vector2 = items[root]["p"]
	var side := ITEM_SIZE.x + 0.05
	it["p"] = clamp_to_board(at + Vector2(side if at.x + side < W / 2 - ITEM_SIZE.x / 2 else -side, 0))
	it["v"] = int(it.get("v", 0)) + 1
	was["v"] = it["v"]
	_bcast(&"_c_item", [top, it])
	Activity.note(self, peer, "arrange")
	_remember(peer, was)
	return top


@rpc("any_peer", "call_local", "reliable")
func request_yank(iid: String) -> void:
	if multiplayer.is_server():
		host_yank(_sender(), iid)


## P24-07: pulled at the wrong tack: the newest string on it comes off. U puts it back.
func host_yank(peer: int, iid: String) -> bool:
	if not _may_touch(peer) or not items.has(iid):
		return false
	var on := stack_of(iid)
	var newest := ""
	for sid: String in strings:
		if (strings[sid]["a"] in on or strings[sid]["b"] in on) and sid.substr(1).to_int() > newest.substr(1).to_int():
			newest = sid
	return newest != "" and host_cut(peer, newest)


func _add_item(peer: int, d: Dictionary, p: Vector2) -> String:
	var iid := _id("i")
	items[iid] = {"d": d, "p": _snap(iid, d, clamp_to_board(p)), "by": peer, "nm": Net.display_name(peer), "c": Net.color_index(peer)}
	_bcast(&"_c_item", [iid, items[iid]])
	return iid


@rpc("any_peer", "call_local", "reliable")
func request_move(iid: String, p: Vector2, final: bool, n: int = 0) -> void:
	if multiplayer.is_server():
		if final:
			_drag_done[_sender()] = maxi(n, int(_drag_done.get(_sender(), 0)))
		host_move(_sender(), iid, p, final)


## P16-09: the card under your own mouse goes where the mouse goes. The host hears about it (request_move) and tells the rest.
func drag_here(iid: String, p: Vector2) -> void:
	if not _visuals.has(iid):
		return
	_own = iid
	_own_until_ms = 0
	_paths.erase(iid)
	_shown[iid] = clamp_to_board(p)
	_show_item(iid, true)
	var now := Time.get_ticks_msec()
	if now - _drag_sent_ms >= int(1000.0 / MOVE_HZ):
		_drag_sent_ms = now
		_drag_n = NetSmooth.clock_ms()
		request_drag.rpc_id(1, iid, p, _drag_n)


## On the way: sent the quick way, a lost one doesn't hold up the next. n: the sender's clock, so everyone
## can play the drag back evenly, and a late one never undoes the final request_move.
@rpc("any_peer", "call_local", "unreliable_ordered")
func request_drag(iid: String, p: Vector2, n: int) -> void:
	if multiplayer.is_server() and n > int(_drag_done.get(_sender(), 0)):
		host_move(_sender(), iid, p, false, n)


## Stopped looking at the board with a card in hand: it is dropped right there.
func let_go() -> void:
	if _own != "" and _own_until_ms == 0:
		drop_here(_own, _shown[_own])


## Let go: it stays put until the host says where it ended up (it may settle into a slot).
func drop_here(iid: String, p: Vector2) -> void:
	_own_until_ms = Time.get_ticks_msec() + 1000
	request_move.rpc_id(1, iid, p, true, _drag_n)


## Host: a drag that will never be finished (they left, or walked too far away). Everyone gets the same last word.
func _abandon_drag(peer: int) -> void:
	var iid := str((_drag_from.get(peer, {}) as Dictionary).get("iid", ""))
	_drag_from.erase(peer)
	if items.has(iid):
		_bcast(&"_c_move", [iid, items[iid]["p"], int(items[iid].get("v", 0))])


func host_move(peer: int, iid: String, p: Vector2, final: bool, n: int = 0) -> bool:
	if items.has(iid) and items[iid].has("w"):  # P24-07: they all hang on the one tack
		p -= items[iid]["o"] as Vector2
		iid = root_of(iid)
	if not _may_touch(peer) or not items.has(iid):
		if final:
			_abandon_drag(peer)
		return false
	var it: Dictionary = items[iid]
	var drag: Dictionary = _drag_from.get(peer, {})
	if drag.get("iid", "") != iid:
		drag = {"iid": iid, "p": it["p"]}
		_drag_from[peer] = drag
	it["p"] = _snap(iid, it["d"], clamp_to_board(p)) if final else clamp_to_board(p)
	it["v"] = int(it.get("v", 0)) + 1  # version: a late unreliable move never undoes a newer one
	_follow(iid)
	if final:
		_bcast(&"_c_move", [iid, it["p"], it["v"]])
		_say_why(peer, it["d"], clamp_to_board(p), it["p"])
		Activity.note(self, peer, "arrange")
		if (it["p"] as Vector2).x > TIMELINE_X and (drag["p"] as Vector2).x <= TIMELINE_X:
			Activity.tally(self, peer, "timeline")
		_drag_from.erase(peer)
		_remember(peer, {"k": "move", "iid": iid, "from": drag["p"], "v": it["v"]})
	else:
		_bcast(&"_c_move_fast", [iid, it["p"], it["v"], n])
	return true


func _snap(iid: String, d: Dictionary, p: Vector2) -> Vector2:
	## P33-19: a thing with a big WHO, HOW or WHY on it takes the next free seat of that patch. When it says something
	## else, or every seat is taken, it hangs just above. Whether it belongs to the answer is nobody's business yet.
	var slot := slot_at(p)
	if slot != "" and str(d.get("kind", "")) != "note":
		var says := str(d.get("slot", ""))
		var seat := free_seat(slot, iid, p) if says == "" or says == slot else -1
		if seat < 0:
			return Vector2(p.x, FOLD_Y + ITEM_SIZE.y / 2 + 0.02)
		return seat_pos(slot, seat)
	if in_doubt(p) and str(d.get("eid", "")) != "":
		return _doubt_seat(iid)
	## P4-06: a timestamped item dropped in the Timeline zone lines up with its time on the ruler.
	if timeline.is_empty() or p.x < TIMELINE_X or str(d.get("stamp", "")) == "":
		return p
	var x: Variant = time_to_x(str(d["stamp"]))
	if x == null:
		return p
	# Two things at about the same time go one above the other.
	var at := Vector2(float(x), RULER_Y + 0.06 + ITEM_SIZE.y / 2)
	while at.y < HEADER_Y - ITEM_SIZE.y / 2:
		var taken := false
		for other: String in items:
			var q: Vector2 = items[other]["p"]
			taken = taken or (other != iid and absf(q.x - at.x) < ITEM_SIZE.x * 0.8 and absf(q.y - at.y) < ITEM_SIZE.y * 0.8)
		if not taken:
			break
		at.y = minf(at.y + ITEM_SIZE.y + 0.02, HEADER_Y - ITEM_SIZE.y / 2)
	return at


## P33-19: it didn't stay where they put it: say why, once, to them.
func _say_why(peer: int, d: Dictionary, wanted: Vector2, got: Vector2) -> void:
	var slot := slot_at(wanted)
	if slot == "" or slot_at(got) != "" or str(d.get("kind", "")) == "note" or _inv() == null:
		return
	var says := str(d.get("slot", ""))
	_inv()._c_toast.rpc_id(peer, "That one says %s, so it doesn't go under %s." % [says.to_upper(), slot.to_upper()] if says != "" and says != slot
		else "%s is full. Take something down first." % slot.to_upper())


## P27-02: side by side in the NOT TRUE patch. When it is full, the next one hangs just above it.
func _doubt_seat(iid: String) -> Vector2:
	var mine: Array[String] = [iid]
	if items.has(iid):
		mine = stack_of(iid)
	var taken: Array = []
	for other: String in items:
		if not (other in mine) and in_doubt(items[other]["p"]) and str(items[other]["d"].get("eid", "")) != "":
			taken.append((items[other]["p"] as Vector2).x)
	var c := doubt_rect().get_center()
	if taken.size() + mine.size() <= DOUBTS:
		for step: float in [0.0, 0.46, 0.23]:  # the ends first, so two can both be read
			var x := doubt_rect().end.x - ITEM_SIZE.x / 2 - 0.02 - step
			if not taken.any(func(t: float) -> bool: return absf(t - x) < 0.1):
				return Vector2(x, c.y)
	return Vector2(c.x, FOLD_Y + ITEM_SIZE.y / 2 + 0.02)


## P33-19: with three seats each, the four patches need more room and this one moves along.
static func doubt_rect() -> Rect2:
	return DOUBT if seats < 3 else Rect2(-3.86, DOUBT.position.y, DOUBT.size.x, DOUBT.size.y)


static func in_doubt(p: Vector2) -> bool:
	return doubt_rect().has_point(p)


## P27-03: the ids of what the team has said isn't true, three at most, oldest first.
func calls() -> Array[String]:
	var ids := items.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return a.substr(1).to_int() < b.substr(1).to_int())
	var out: Array[String] = []
	for iid: String in ids:
		var eid := str(items[iid]["d"].get("eid", ""))
		if eid != "" and in_doubt(items[iid]["p"]) and not (eid in out) and out.size() < DOUBTS:
			out.append(eid)
	return out


## P27-02: what the team has made of a pinned thing so far, from where it hangs and the twine on it ("" when nothing).
## It only ever repeats what the team did, never whether they are right.
func quality(iid: String) -> String:
	if not items.has(iid):
		return ""
	if in_doubt(items[iid]["p"]) and str(items[iid]["d"].get("eid", "")) != "":
		return "NOT TRUE, WE THINK"
	for kind: Array in [["contradicts", "CLASHES WITH", "DISPUTED"], ["supports", "BACKED UP BY", "BACKED UP"]]:
		for s: Dictionary in strings.values():
			if s["t"] == kind[0] and iid in [s["a"], s["b"]]:
				var other: String = s["b"] if s["a"] == iid else s["a"]
				var no := EvidenceType.number(items.get(other, {}).get("d", {}))
				return "%s %s" % [kind[1], no] if no != "" else kind[2]
	return ""


static func section_at(p: Vector2) -> String:
	for name: String in SECTIONS:
		if (SECTIONS[name] as Rect2).has_point(p):
			return name
	return ""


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
	_undo.erase(peer)  # the sheet is in their hands now; nothing to undo
	return true


func _remove_item(iid: String) -> void:
	var stack := stack_of(iid)
	if stack.size() > 1 and stack[0] == iid:  # P24-07: the next one gets the tack
		var heir := stack[1]
		items[heir].erase("w")
		items[heir].erase("o")
		for i: int in range(2, stack.size()):
			items[stack[i]]["w"] = heir
			items[stack[i]]["o"] = STACK_STEP * (i - 1)
		_follow(heir)
		items.erase(iid)
		for i: int in range(1, stack.size()):
			_bcast(&"_c_item", [stack[i], items[stack[i]]])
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
	## P4-04 + P4-07: run string between two pinned items.
	if not _may_touch(peer) or a == b or not items.has(a) or not items.has(b) or root_of(a) == root_of(b) or not (type in STRING_TYPES or type == PLAIN):
		return ""
	for sid: String in strings:
		var s: Dictionary = strings[sid]
		if (s["a"] == a and s["b"] == b) or (s["a"] == b and s["b"] == a):
			if type == PLAIN:
				return sid  # plain twine never takes a meaning off again
			if s["t"] != type:
				_remember(peer, {"k": "retype", "sid": sid, "old": s["t"], "new": type})
			s["t"] = type  # re-stringing the same pair just changes its type
			_bcast(&"_c_string", [sid, s])
			return sid
	var sid := _id("s")
	Activity.note(self, peer, "string")
	strings[sid] = {"a": a, "b": b, "t": type, "by": peer, "nm": Net.display_name(peer), "c": Net.color_index(peer)}
	_bcast(&"_c_string", [sid, strings[sid]])
	_remember(peer, {"k": "string", "sid": sid})
	return sid


@rpc("any_peer", "call_local", "reliable")
func request_cut(sid: String) -> void:
	if multiplayer.is_server():
		host_cut(_sender(), sid)


func host_cut(peer: int, sid: String) -> bool:
	if not _may_touch(peer) or not strings.has(sid):
		return false
	_remember(peer, {"k": "cut", "s": strings[sid].duplicate()})
	_remove_string(sid)
	return true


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
		var iid := _add_item(peer, {"title": "", "text": text, "kind": "note", "stamp": "", "eid": "", "role": ""}, p)
		_remember(peer, {"k": "pin", "iid": iid})
		return iid
	if not (items.has(on) or strings.has(on)):
		return ""
	for nid: String in notes:
		if notes[nid]["on"] == on:  # one note per thing: writing again replaces it
			_remember(peer, {"k": "noteedit", "nid": nid, "old": notes[nid]["text"], "new": text})
			notes[nid]["text"] = text
			notes[nid]["nm"] = Net.display_name(peer)
			notes[nid]["c"] = Net.color_index(peer)
			_bcast(&"_c_note", [nid, notes[nid]])
			return nid
	var nid := _id("n")
	notes[nid] = {"on": on, "p": p, "text": text, "by": peer, "nm": Net.display_name(peer), "c": Net.color_index(peer)}
	_bcast(&"_c_note", [nid, notes[nid]])
	_remember(peer, {"k": "note", "nid": nid})
	return nid


@rpc("any_peer", "call_local", "reliable")
func request_post_note(text: String) -> void:
	if multiplayer.is_server():
		host_post_note(_sender(), text)


func host_post_note(peer: int, text: String) -> String:
	## P15-06: a pocket-notebook line goes up as an attributed sticky in a free spot of the EVIDENCE zone.
	var spot := Vector2(-1.4, 0.62)
	for i: int in 24:
		var p := Vector2(-1.4 + (i % 8) * 0.4, 0.62 - (i / 8) * 0.3)
		if item_at(p) == "":
			spot = p
			break
	return host_note(peer, "", spot, text)


@rpc("any_peer", "call_local", "reliable")
func request_remove_note(nid: String) -> void:
	if multiplayer.is_server():
		host_remove_note(_sender(), nid)


func host_remove_note(peer: int, nid: String) -> bool:
	if not _may_touch(peer) or not notes.has(nid):
		return false
	_remember(peer, {"k": "unnote", "n": notes[nid].duplicate()})
	notes.erase(nid)
	_bcast(&"_c_remove", ["note", nid])
	return true


# --- P16: drop, resume (a rejoiner gets the board from the late-join full sync above) ------------

func host_dropped(peer: int) -> void:
	_undo.erase(peer)
	_abandon_drag(peer)
	_drag_done.erase(peer)


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	return {"items": items.duplicate(true), "strings": strings.duplicate(true), "notes": notes.duplicate(true), "next": _next}


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	items = s["items"]
	strings = s["strings"]
	notes = s["notes"]
	_next = int(s["next"])
	_bcast(&"_c_full", [_state()])


# --- P15-07: undo --------------------------------------------------------------------------------

func _remember(peer: int, action: Dictionary) -> void:
	_undo[peer] = action


func can_undo(peer: int) -> bool:
	return _undo.has(peer)


@rpc("any_peer", "call_local", "reliable")
func request_undo() -> void:
	if multiplayer.is_server():
		host_undo(_sender())


func host_undo(peer: int) -> bool:
	## Undo your own last action, only if nobody has changed that thing since (host-validated).
	if not _may_touch(peer) or not _undo.has(peer):
		return false
	var a: Dictionary = _undo[peer]
	_undo.erase(peer)
	var ok := false
	match str(a["k"]):
		"pin":
			var iid: String = a["iid"]
			if items.has(iid):
				if str(items[iid]["d"].get("kind", "")) == "note":
					_remove_item(iid)
					ok = true
				else:
					ok = host_unpin(peer, iid)  # back into your hands, like taking it down
		"move":
			var iid: String = a["iid"]
			if items.has(iid) and int(items[iid].get("v", 0)) == int(a["v"]):
				var it: Dictionary = items[iid]
				it["p"] = a["from"]
				it["v"] = int(it["v"]) + 1
				_follow(iid)
				_bcast(&"_c_move", [iid, it["p"], it["v"]])
				ok = true
		"split":
			var iid: String = a["iid"]
			if items.has(iid) and items.has(a["w"]) and not items[a["w"]].has("w") and not items[iid].has("w") and int(items[iid].get("v", 0)) == int(a["v"]) \
					and stack_of(a["w"]).size() < STACK and stack_of(iid).size() == 1:
				items[iid]["w"] = a["w"]
				items[iid]["o"] = a["o"]
				_follow(a["w"])
				_bcast(&"_c_item", [iid, items[iid]])
				ok = true
		"string":
			if strings.has(a["sid"]):
				_remove_string(a["sid"])
				ok = true
		"retype":
			var s: Dictionary = strings.get(a["sid"], {})
			if not s.is_empty() and s["t"] == a["new"]:
				s["t"] = a["old"]
				_bcast(&"_c_string", [a["sid"], s])
				ok = true
		"cut":
			var s: Dictionary = a["s"]
			if items.has(s["a"]) and items.has(s["b"]) and not _strung(s["a"], s["b"]):
				var sid := _id("s")
				strings[sid] = s
				_bcast(&"_c_string", [sid, s])
				ok = true
		"note":
			if notes.has(a["nid"]):
				notes.erase(a["nid"])
				_bcast(&"_c_remove", ["note", a["nid"]])
				ok = true
		"noteedit":
			var n: Dictionary = notes.get(a["nid"], {})
			if not n.is_empty() and n["text"] == a["new"]:
				n["text"] = a["old"]
				_bcast(&"_c_note", [a["nid"], n])
				ok = true
		"unnote":
			var n: Dictionary = a["n"]
			if items.has(n["on"]) or strings.has(n["on"]):
				var nid := _id("n")
				notes[nid] = n
				_bcast(&"_c_note", [nid, n])
				ok = true
	_undo.erase(peer)  # an undo is never itself undone (host_unpin may have cleared it already)
	return ok


func _strung(a: String, b: String) -> bool:
	for s: Dictionary in strings.values():
		if (s["a"] == a and s["b"] == b) or (s["a"] == b and s["b"] == a):
			return true
	return false


# --- P15-03: theory slots ------------------------------------------------------------------------

static func slot_rect(slot: String) -> Rect2:
	var w := SLOT_WIDE[seats - 1]
	return Rect2(SLOT_LEFT[seats - 1] + SLOTS.find(slot) * (w + 0.05 if seats == 1 else w + 0.03), SLOT_Y - SLOT_SIZE.y / 2, w, SLOT_SIZE.y)


## P33-19: where the n-th thing in a patch hangs. A single one hangs at the end, so the word stays readable.
static func seat_pos(slot: String, seat: int) -> Vector2:
	var r := slot_rect(slot)
	var step := (r.size.x - ITEM_SIZE.x) / maxi(1, seats - 1)
	return Vector2(r.end.x - ITEM_SIZE.x / 2 - 0.02 if seats == 1 else r.position.x + ITEM_SIZE.x / 2 + seat * step, r.get_center().y)


## The seat nearest to `p` that nothing else has (-1: they are all taken).
func free_seat(slot: String, iid: String, p: Vector2) -> int:
	var mine := stack_of(iid) if items.has(iid) else ([iid] as Array[String])
	var best := -1
	for i: int in seats:
		var at := seat_pos(slot, i)
		var taken := false
		for other: String in items:
			taken = taken or (not other in mine and not items[other].has("w") and str(items[other]["d"].get("kind", "")) != "note" and (items[other]["p"] as Vector2).distance_to(at) < 0.12)
		if not taken and (best < 0 or absf(at.x - p.x) < absf(seat_pos(slot, best).x - p.x)):
			best = i
	return best


## P33-19: how many seats of a patch have something with the right word on it.
func filled(slot: String) -> int:
	return items.values().filter(func(it: Dictionary) -> bool: return str(it["d"].get("slot", "")) == slot and slot_at(it["p"]) == slot and not it.has("w")).size()


## P33-19: up before anybody got here. White tack: nobody's.
func host_hang(d: Dictionary, p: Vector2) -> void:
	var iid := _id("i")
	items[iid] = {"d": d, "p": _snap(iid, d, p), "by": 0, "nm": "came with the case", "c": -1}
	_bcast(&"_c_item", [iid, items[iid]])


static func slot_at(p: Vector2) -> String:
	for slot: String in SLOTS:
		if slot_rect(slot).has_point(p):
			return slot
	return ""


func slot_contents(slot: String) -> Array[String]:
	## What the team has pinned into a slot, as short labels (any peer: built from the replicated board).
	var out: Array[String] = []
	var ids: Array = items.keys()
	ids.sort_custom(func(x: String, y: String) -> bool: return (items[x]["p"] as Vector2).x < (items[y]["p"] as Vector2).x)
	for iid: String in ids:
		if slot_at(items[iid]["p"]) == slot:
			var d: Dictionary = items[iid]["d"]
			var k := str(d.get("kind", ""))
			out.append(("Theory: " + str(d.get("text", ""))) if k == "theory" else (("Note: " + str(d.get("text", ""))) if k == "note" else str(d.get("title", ""))))
	return out


func find_eid(eid: String) -> String:
	for iid: String in items:
		if str(items[iid]["d"].get("eid", "")) == eid:
			return iid
	return ""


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


## P4-09: key links found = a string of the right type between the two listed items (either direction). P34-08: a clue
## that says it all by itself counts once it hangs in a place under its own word.
func key_links_found() -> int:
	var found := 0
	for k: Dictionary in _case.get("key_links", []):
		if k["b"] == "":
			found += 1 if items.values().any(func(it: Dictionary) -> bool: return str(it["d"].get("eid", "")) == k["a"] and slot_at(it["p"]) == k["answers"] and not it.has("w")) else 0
			continue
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
		parts.append("%s:%.3f,%.3f:%s" % [iid, p.x, p.y, items[iid].get("nm", "")])
	ids = strings.keys()
	ids.sort()
	for sid: String in ids:
		parts.append("%s:%s-%s:%s:%s" % [sid, strings[sid]["a"], strings[sid]["b"], strings[sid]["t"], strings[sid].get("nm", "")])
	ids = notes.keys()
	ids.sort()
	for nid: String in ids:
		parts.append("%s:%s:%s:%s" % [nid, notes[nid]["on"], notes[nid]["text"], notes[nid].get("nm", "")])
	return "|".join(parts).hash()


# --- host -> clients -----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_full(state: Dictionary) -> void:
	items = state["items"]
	strings = state["strings"]
	notes = state["notes"]
	timeline = state["timeline"]
	doodle = state["doodle"]
	_set_seats(int(state["seats"]))
	_rebuild()


@rpc("authority", "call_local", "reliable")
func _c_item(iid: String, it: Dictionary) -> void:
	items[iid] = it
	_draw_item(iid, true)
	for other: String in items:  # P24-07: a sheet may have joined or left somebody's tack
		_redraw_strings_for(other)
	_redraw_notes()
	changed.emit()


@rpc("authority", "call_local", "unreliable_ordered")
func _c_move_fast(iid: String, p: Vector2, v: int, ms: int) -> void:
	if items.has(iid) and v >= int(items[iid].get("v", 0)):
		items[iid]["p"] = p
		items[iid]["v"] = v
		_follow(iid)
		if ms > 0 and iid != _own:
			var path: NetSmooth = _paths.get(iid)
			if path == null or absi(ms - int(path.newest()[NetSmooth.MS])) > 500:  # a new drag, or somebody else's clock
				path = NetSmooth.new(false, 1300.0 / MOVE_HZ)  # slack enough for one lost message
				_paths[iid] = path
			path.push(NetSmooth.pack_at(ms, Vector3(p.x, p.y, 0), Vector3.ZERO))
		_glide(iid)


@rpc("authority", "call_local", "reliable")
func _c_move(iid: String, p: Vector2, v: int) -> void:
	if not items.has(iid) or v < int(items[iid].get("v", 0)):
		return
	items[iid]["p"] = p
	items[iid]["v"] = v
	_follow(iid)
	if iid == _own and _own_until_ms != 0:
		_own = ""
	if _paths.has(iid):
		(_paths[iid] as NetSmooth).set_meta("over", true)
	_glide(iid)
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_string(sid: String, s: Dictionary) -> void:
	var is_new := not strings.has(sid)
	strings[sid] = s
	_draw_string(sid)
	if is_new and _visuals.has(s["a"]):
		Sfx.play_at(_visuals[s["a"]] as Node3D, "twang", -6.0, 10.0, randf_range(0.9, 1.15))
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
			_shown.erase(id)
			_paths.erase(id)
			if id == _own:
				_own = ""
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
	_shown = {}
	_paths = {}
	_own = ""
	var falling: Array = _visuals.values()
	_visuals = {}
	items = {}
	strings = {}
	notes = {}
	timeline = {}
	_set_seats(1)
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
	_shown = {}
	_paths = {}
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
		l.font = Fonts.typed()
		l.font_size = 25
		l.line_spacing = -7
		l.pixel_size = 0.004
		l.outline_size = 0
		l.modulate = Palette.COLORS["charcoal"]
		l.position = Vector3(float(time_to_x(label)), RULER_Y - 0.06, 0.002)
		_root.add_child(l)
		_ruler_labels.append(l)


## How far a thing stands off the cork: later pins lie on top, and no two share a plane.
static func _lift(iid: String) -> float:
	return 0.007 + (iid.substr(1).to_int() % 90) * 0.0003


func _draw_item(iid: String, fresh: bool) -> void:
	if not _visuals.has(iid):
		var it: Dictionary = items[iid]
		var d: Dictionary = it["d"]
		var node := Node3D.new()
		node.name = iid
		if str(d.get("kind", "")) == "note":
			node.add_child(_sticky(str(d.get("text", "")), int(it.get("c", 0)), _lift(iid)))
		else:
			var quad := MeshInstance3D.new()
			quad.name = "Paper"
			var qm := QuadMesh.new()
			qm.size = ITEM_SIZE
			quad.mesh = qm
			quad.position.z = _lift(iid)
			quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # the piece has its own drawn in
			quad.visible = false
			node.add_child(quad)
			_show_piece.call_deferred(iid, quad.get_instance_id())
		node.add_child(_tack(int(it.get("c", 0)), item_size(iid).y / 2 - TACK_DOWN))
		node.rotation.z = [0.02, -0.025, 0.0, 0.03, -0.015][iid.substr(1).to_int() % 5]
		_root.add_child(node)
		_visuals[iid] = node
		if fresh:
			_thunk(node)
	_place_item(iid)


## A sticky in the writer's colour: the colour says who, so the note doesn't have to.
func _sticky(text: String, color: int, z: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Paper"
	for part: Array in [[Color(0.12, 0.07, 0.03, 0.30), Vector3(0.006, -0.009, z - 0.0001)], [Palette.player_color(color).lerp(Color(1.0, 0.95, 0.62), 0.45), Vector3(0, 0, z)]]:
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = NOTE_SIZE
		quad.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = part[0]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if (part[0] as Color).a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		quad.material_override = mat
		quad.position = part[1]
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(quad)
	var l := Label3D.new()
	l.name = "Text"
	l.font = Fonts.scrawl()
	l.pixel_size = 0.0016
	l.outline_size = 0
	l.width = (NOTE_SIZE.x - 0.03) / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = BoardPiece.INK
	l.position = Vector3(0, -0.02, z + 0.0002)
	root.add_child(l)
	_write_on(l, text)
	return root


## The words fill the note: a short note is a loud one.
static func _write_on(l: Label3D, text: String) -> void:
	l.text = text
	var pt := 72
	while pt > 26:
		var need := l.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, l.width, pt)
		var widest := 0.0
		for w: String in text.split(" ", false):
			widest = maxf(widest, l.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x)
		if need.y <= (NOTE_SIZE.y - 0.08) / l.pixel_size and widest <= l.width:
			break
		pt -= 2
	l.font_size = pt


func _tack(color: int, y: float) -> MeshInstance3D:
	var tack := MeshInstance3D.new()
	tack.name = "Tack"
	var sm := SphereMesh.new()
	sm.radius = 0.024
	sm.height = 0.036
	sm.radial_segments = 16
	sm.rings = 8
	tack.mesh = sm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Palette.player_color(color) if color >= 0 else Look.CARD
	tack.material_override = tm
	tack.position = Vector3(0, y, 0.040)
	return tack


func _show_piece(iid: String, quad_id: int) -> void:
	if not items.has(iid):
		return
	var tex := await BoardPiece.render(self, items[iid]["d"])
	var quad := instance_from_id(quad_id) as MeshInstance3D  # gone if the board was redrawn meanwhile
	if tex and quad:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.albedo_color = Color(1.3, 1.3, 1.3)  # the office tone mapping would turn white paper grey
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		quad.material_override = mat
		quad.visible = true
		_retone()


## P27-02: what the team doesn't believe goes grey. A picture of its own would be one more thing to read.
func _retone() -> void:
	for iid: String in _visuals:
		var node := _visuals[iid] as Node3D
		if not items.has(iid) or not is_instance_valid(node):
			continue
		var quad := node.get_node_or_null("Paper") as MeshInstance3D
		if quad and quad.material_override is StandardMaterial3D:
			var grey := in_doubt(items[iid]["p"]) and str(items[iid]["d"].get("eid", "")) != ""
			(quad.material_override as StandardMaterial3D).albedo_color = Color(0.60, 0.60, 0.62) if grey else Color(1.3, 1.3, 1.3)


func _place_item(iid: String) -> void:
	var node: Node3D = _visuals.get(iid)
	if node == null:
		return
	if iid != _own:
		_shown.erase(iid)
		_paths.erase(iid)
	_show_item(iid, false)


## P16-09: start moving a card towards where it belongs now.
func _glide(iid: String) -> void:
	if iid != _own and not _shown.has(iid) and _visuals.has(iid):
		var at := (_visuals[iid] as Node3D).position
		_shown[iid] = Vector2(at.x, at.y)


func _process(delta: float) -> void:
	if _own != "" and _own_until_ms != 0 and Time.get_ticks_msec() > _own_until_ms:
		_own = ""
	var step := 1.0 - exp(-GLIDE * delta)
	for iid: String in _shown.keys():
		if iid == _own:
			continue
		var to: Vector2 = items[iid]["p"]
		if _paths.has(iid):  # still being dragged: follow the way it went
			var path := _paths[iid] as NetSmooth
			var way: Vector3 = path.sample()[NetSmooth.POS]
			if path.play_ms() > int(path.newest()[NetSmooth.MS]) + (0 if path.has_meta("over") else 400):
				_paths.erase(iid)
			_shown[iid] = (_shown[iid] as Vector2).lerp(Vector2(way.x, way.y), 1.0 - exp(-40.0 * delta))
			_show_item(iid, true)
			continue
		_shown[iid] = (_shown[iid] as Vector2).lerp(to, step)
		if (_shown[iid] as Vector2).distance_to(to) < 0.001:
			_place_item(iid)
		else:
			_show_item(iid, true)
	for peer: int in _cursor_nodes:
		if cursors.has(peer):
			var hand := _cursor_nodes[peer] as Node3D
			hand.position = hand.position.lerp(Vector3(cursors[peer].x, cursors[peer].y, 0.12), step)


## How far a card is drawn from where it belongs.
func _drift(iid: String) -> Vector2:
	iid = root_of(iid)
	return (_shown[iid] as Vector2) - (items[iid]["p"] as Vector2) if _shown.has(iid) and items.has(iid) else Vector2.ZERO


func _show_item(iid: String, moving: bool) -> void:
	for m: String in stack_of(iid):  # what hangs on the same tack comes along
		if not _visuals.has(m):
			continue
		var p: Vector2 = (items[m]["p"] as Vector2) + _drift(m)
		var node := _visuals[m] as Node3D
		node.position = Vector3(p.x, p.y, 0.0)
		(node.get_node("Tack") as Node3D).visible = not items[m].has("w")
		_redraw_strings_for(m, moving)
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


func _redraw_strings_for(iid: String, moving: bool = false) -> void:
	for sid: String in strings:
		if strings[sid]["a"] == iid or strings[sid]["b"] == iid:
			_draw_string(sid, moving)


## moving: coarser twine, cheap enough to redraw every frame.
func _draw_string(sid: String, moving: bool = false) -> void:
	if _visuals.has(sid):
		(_visuals[sid] as Node).free()
		_visuals.erase(sid)
	var s: Dictionary = strings[sid]
	if not (items.has(s["a"]) and items.has(s["b"])):
		return
	var a := tack_point(s["a"]) + _drift(s["a"])
	var b := tack_point(s["b"]) + _drift(s["b"])
	var node := MeshInstance3D.new()
	node.name = sid
	node.mesh = _twine(a, b, 0.0 if s["t"] == "contradicts" else minf(0.25, a.distance_to(b) * 0.09), STRING_COLORS[s["t"]], 0.06 if moving else 0.012)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for end: Vector2 in [a, b]:  # a loop of the same twine round each tack shows where it is tied
		var knot := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.024 + 0.010 * (sid.substr(1).to_int() % 3)
		tm.outer_radius = tm.inner_radius + 0.012
		tm.rings = 20
		tm.ring_segments = 6
		knot.mesh = tm
		var km := StandardMaterial3D.new()
		km.albedo_color = STRING_COLORS[s["t"]]
		km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		knot.material_override = km
		knot.rotation.x = PI / 2
		knot.position = Vector3(end.x, end.y, 0.040)
		knot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(knot)
	_root.add_child(node)
	_visuals[sid] = node


## Two-ply twine: a sagging cord whose light and dark strands wind round each other. It lies flat on the cork and
## passes behind every pinned thing, so it never crosses anybody's words.
static func _twine(a: Vector2, b: Vector2, sag: float, color: Color, turn_m: float = 0.012) -> ArrayMesh:
	const SIDES: int = 6
	const THICK: float = 0.009
	var turns := maxi(8, int(a.distance_to(b) / turn_m))
	var rings: Array[PackedVector3Array] = []
	for i: int in turns + 1:
		var t := float(i) / turns
		var p := a.lerp(b, t) + Vector2(0, -sag * 4.0 * t * (1.0 - t))
		var along := (b - a) + Vector2(0, -sag * 4.0 * (1.0 - 2.0 * t))
		var side := along.orthogonal().normalized()
		var ring := PackedVector3Array()
		for k: int in SIDES:
			var w := TAU * k / SIDES
			ring.append(Vector3(p.x, p.y, 0.0045 + 0.0012 * sin(w)) + Vector3(side.x, side.y, 0) * THICK * cos(w))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in turns:
		for k: int in SIDES:
			var n := (k + 1) % SIDES
			st.set_color(color if (k + i) % SIDES < 4 else color.darkened(0.38))
			for v: Vector3 in [rings[i][k], rings[i + 1][k], rings[i + 1][n], rings[i][k], rings[i + 1][n], rings[i][n]]:
				st.add_vertex(v)
	return st.commit()


func _redraw_notes() -> void:
	for nid: String in notes:
		var n: Dictionary = notes[nid]
		var node: Node3D = _visuals.get(nid)
		if node and node.get_meta("c", -1) != int(n.get("c", 0)):  # somebody else rewrote it
			node.free()
			node = null
		if node == null:
			node = _sticky(str(n["text"]), int(n.get("c", 0)), 0.064)
			node.name = nid
			node.set_meta("c", int(n.get("c", 0)))
			_root.add_child(node)
			_visuals[nid] = node
		var l := node.get_node("Text") as Label3D
		if l.text != str(n["text"]):
			_write_on(l, str(n["text"]))
		var p := note_pos(nid)
		var on := str(n["on"])
		if strings.has(on):
			p += (_drift(strings[on]["a"]) + _drift(strings[on]["b"])) / 2
		else:
			p += _drift(on)
		node.position = Vector3(p.x, p.y, 0.0)
		node.rotation.z = 0.06 if nid.substr(1).to_int() % 2 == 0 else -0.05


## P33-19: the patches of this case.
func _set_seats(n: int) -> void:
	seats = n
	if _built_seats != n:
		_build_slots()


func _build_slots() -> void:
	## P15-03: three darker patches of cork along the bottom of the EVIDENCE zone, labelled WHO? HOW? WHY?.
	## They sit just in front of the cork and behind every pinned thing (no shared plane with either).
	## P27-02: and a fourth for what isn't true.
	## P33-19: with more than one seat, every free seat has the word on it.
	_built_seats = seats
	for n: Node in _root.get_children():
		if n.has_meta("slot"):
			_root.remove_child(n)
			n.queue_free()
	_patch("doubt", doubt_rect(), [Vector2(doubt_rect().position.x + 0.235, SLOT_Y)])
	for slot: String in SLOTS:
		var at: Array = [Vector2(slot_rect(slot).position.x + 0.235, SLOT_Y)]
		if seats > 1:
			at = range(seats).map(func(i: int) -> Vector2: return seat_pos(slot, i))
		_patch(slot, slot_rect(slot), at)
	slots_changed.emit()


func _patch(slot: String, r: Rect2, words: Array) -> void:
	var patch := MeshInstance3D.new()
	patch.name = "Slot_" + slot
	patch.set_meta("slot", slot)
	var qm := QuadMesh.new()
	qm.size = r.size
	patch.mesh = qm
	patch.material_override = _shade(0.30, -1)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.position = Vector3(r.get_center().x, r.get_center().y, 0.0008)
	for i: int in words.size():
		var at: Vector2 = words[i]
		if seats > 1 and slot != "doubt" and i % 2 == 0:  # every other seat a shade darker, so they can be counted
			var seat := MeshInstance3D.new()
			var sm := QuadMesh.new()
			sm.size = Vector2(r.size.x / seats - 0.02, r.size.y - 0.03)
			seat.mesh = sm
			seat.material_override = _shade(0.22, 0)
			seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seat.position = Vector3((i + 0.5) * r.size.x / seats - r.size.x / 2, 0, 0.0002)
			patch.add_child(seat)
		var l := Label3D.new()
		l.text = slot.to_upper() + "?" if slot != "doubt" else "NOT\nTRUE"
		l.line_spacing = -14
		l.font = Fonts.bold()
		l.font_size = 80 if seats < 3 or slot == "doubt" else 64
		l.pixel_size = 0.0022
		l.outline_size = 0
		l.modulate = Color(1.0, 0.95, 0.82, 0.85)
		l.render_priority = 1
		var x := at.x if seats == 1 or slot == "doubt" else r.position.x + (i + 0.5) * r.size.x / seats
		l.position = Vector3(x - r.get_center().x, 0, 0.0004)
		patch.add_child(l)
	_root.add_child(patch)


static func _shade(much: float, order: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.15, 0.07, much)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.render_priority = order
	return mat


func highlight(iid: String) -> void:
	## P15-08: "find on board" from a station: a bouncing yellow arrow over the item for a few seconds (local only).
	if _highlight and is_instance_valid(_highlight):
		_highlight.queue_free()
	_highlight = null
	if not items.has(iid):
		return
	var arrow := Label3D.new()
	arrow.text = "▼ HERE"
	arrow.font = Fonts.bold()
	arrow.font_size = 96
	arrow.pixel_size = 0.003
	arrow.outline_size = 18
	arrow.modulate = Color(1.0, 0.85, 0.1)
	var p: Vector2 = items[iid]["p"]
	var top := p.y + item_size(iid).y / 2 + 0.12
	arrow.position = Vector3(p.x, top, 0.15)
	_root.add_child(arrow)
	_highlight = arrow
	var tw := arrow.create_tween().set_loops(14)
	tw.tween_property(arrow, "position:y", top + 0.08, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(arrow, "position:y", top, 0.35).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(10.0).timeout.connect(func() -> void:
		if is_instance_valid(arrow):
			arrow.queue_free())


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
			name_tag.font = Fonts.hand()
			name_tag.font_size = 32
			name_tag.pixel_size = 0.0025
			name_tag.outline_size = 8
			name_tag.position = Vector3(0, -0.11, 0)
			name_tag.modulate = Palette.player_color(Net.color_index(peer))
			node.add_child(name_tag)
			_root.add_child(node)
			_cursor_nodes[peer] = node
			node.position = Vector3(cursors[peer].x, cursors[peer].y, 0.12)  # from here on it glides (_process)


# --- P4-10: snapshot ---------------------------------------------------------------------------

func take_snapshot() -> Texture2D:
	## Renders the board through an orthographic camera into an image (results + Case Wall).
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = Vector2i(int((W + extra) * 100), 220)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = H + 0.1
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	vp.add_child(cam)
	add_child(vp)
	cam.global_transform = Transform3D(global_transform.basis, to_world(Vector2(-extra / 2, 0), 3.0))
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
