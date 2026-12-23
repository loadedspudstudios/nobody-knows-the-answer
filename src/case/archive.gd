class_name Archive
extends Node
## Phase 13: the Records Archive (docs/03_Development_Phases.md, P13-03 to P13-05).
##
## P13-01 (Josh, 2026-12-20): until the Records Clerk (role 5) exists, ANY role can use the Archive.
##
## Find-the-file (one per case): crank open 1 of 3 aisles (Financial, Personnel, Witness), pick 1 of 3 shelves
## (filed Jan-Apr, May-Aug, Sep-Dec) and 1 of 3 boxes (by code). The aisle, date and code are printed on a visible
## item another role holds, so somebody has to read it out. The right box unlocks the case's hidden Archive file for
## the holders of the aisle's role (Financial -> Intel, Personnel -> Lead, Witness -> Field), never anyone else.
## A wrong box locks the stacks for 3 s; 1 in 3 wrong boxes is misfiled and holds something silly (P13-05).
## P13-04: the stacks are mobile shelving, so only one aisle is open at a time. Cranking another aisle shut on
## someone squeezes them in for 3 s (comedy, not a fail), then pops them out. The top shelf needs the rolling ladder,
## which rolls to whichever aisle is open; whoever is on it rides along.
##
## Host-authoritative and private: the answer never leaves the host. The search screen (aisle names, shelf dates,
## box codes, results) only goes to the Archive's viewers (SideRoom.host_viewers(): every role holder, never ghosts).
## Everyone gets the public state (open aisle, jam, ladder rider, file found) so the room moves the same everywhere.

signal view_changed(view: Dictionary)
signal public_changed
signal box_opened(gag: bool)

const AISLES: Array[String] = ["financial", "personnel", "witness"]
const AISLE_NAMES: Array[String] = ["FINANCIAL RECORDS", "PERSONNEL RECORDS", "WITNESS STATEMENTS"]
const AISLE_ROLES: Dictionary = {"financial": Roles.INTEL, "personnel": Roles.LEAD, "witness": Roles.FIELD}
const SHELVES: Array[String] = ["JAN - APR", "MAY - AUG", "SEP - DEC"]
const SHELF_NAMES: Array[String] = ["bottom", "middle", "top"]
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const TOP_SHELF: int = 2
const WRONG_LOCK_S: float = 3.0
const STUCK_S: float = 3.0
const CRANK_S: float = 1.1  # carriage travel time (visual)
## P13-05: what a misfiled box holds. The fan mail gets the Supervisor on the intercom.
const GAGS: Array[String] = [
	"half a ham sandwich. Still warm. Nobody knows why",
	"the Supervisor's fan mail. All of it is from the Supervisor",
	"a rubber duck in a tiny trench coat",
	"37 left socks, alphabetised",
	"a 'World's Okayest Detective' trophy",
	"a framed photo of this exact box",
]
const FAN_MAIL: int = 1
const DULL: Array[String] = [
	"parking appeals from 1994", "fire drill sign-in sheets, every single one", "the minutes of the Stapler Committee",
	"photocopies of photocopies", "a box of empty folders labelled 'FULL'", "printer warranty cards (all expired)",
]

# --- public (every peer) ---
var open_aisle: int = 1
var jam_aisle: int = -1  # an aisle squeezed half shut on somebody for STUCK_S
var ladder_peer: int = 0
var file_found: bool = false
# --- this peer's private view (role holders only) ---
var view: Dictionary = {}

# --- host only ---
var views_sent: Dictionary = {}  # peer -> count (autotest privacy check)
var picks_seen: int = 0  # autotest: wrong boxes opened
var gags_seen: int = 0
var last_squeezed: Array = []  # autotest: who the last crank squeezed
var _ar: Dictionary = {}
var _lock_ms: Dictionary = {}  # peer -> ticks
var _last: Dictionary = {}  # peer -> String
var _jam_until_ms: int = 0
var _gag_seed: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		Net.player_added.connect(func(peer: int) -> void:
			_c_public.rpc_id(peer, open_aisle, jam_aisle, ladder_peer, file_found))
		Net.player_removed.connect(func(peer: int) -> void:
			if peer == ladder_peer:
				ladder_peer = 0
				_sync())


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func room() -> SideRoom:
	for r: Node in get_tree().get_nodes_in_group("side_rooms"):
		if (r as SideRoom).id == "archive":
			return r as SideRoom
	return null


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _ar.is_empty()


static func shelf_of(date: String) -> int:
	## "14 Oct" -> 2 (Sep-Dec, the top shelf). -1 if it doesn't parse (the validator catches that first).
	var parts := date.split(" ")
	if parts.size() != 2 or not (parts[1] in MONTHS):
		return -1
	return MONTHS.find(parts[1]) / 4


# --- host: lifecycle ----------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	_ar = case_data.get("archive", {}) if "archive" in case_data.get("rooms", []) else {}
	_rng.randomize()
	_gag_seed = _rng.randi()
	_lock_ms = {}
	_last = {}
	views_sent = {}
	picks_seen = 0
	gags_seen = 0
	file_found = false
	_sync()


func host_end() -> void:
	_ar = {}
	file_found = false
	_sync()
	_c_view.rpc({})


func host_available() -> bool:
	return _active()


func host_viewer_ok(peer: int) -> bool:
	var r := room()
	return r != null and peer in r.host_viewers()


func _in_room(peer: int) -> bool:
	var p := Player.find(get_tree(), peer)
	return p != null and room() != null and room().contains_point(p.global_position)


## Someone used the stacks (Player.request_interact already checked the distance). In a case that opens the
## Archive the search screen opens; any other time the stacks just crank to the next aisle, for fun.
func host_use_stacks(peer: int) -> void:
	if _active():
		if host_viewer_ok(peer) and _in_room(peer):
			_push(peer, true)
		return
	if Session.state != Session.State.INVESTIGATION and _in_room(peer):
		host_crank(peer, (open_aisle + 1) % 3)


@rpc("any_peer", "call_local", "reliable")
func request_crank(aisle: int) -> void:
	host_crank(_sender(), aisle)


@rpc("any_peer", "call_local", "reliable")
func request_pick(aisle: int, shelf: int, box: int) -> void:
	host_pick(_sender(), aisle, shelf, box)


@rpc("any_peer", "call_local", "reliable")
func request_ladder() -> void:
	host_ladder(_sender())


## P13-04: open another aisle. Anyone standing in the aisle that closes gets squeezed for 3 s, then popped out.
func host_crank(peer: int, aisle: int) -> void:
	if not multiplayer.is_server() or aisle < 0 or aisle > 2 or not _in_room(peer):
		return
	if _active() and not host_viewer_ok(peer):
		return
	Activity.note(self, peer, "room")
	if aisle == open_aisle:
		if _active():
			_push(peer, false)
		return
	if Time.get_ticks_msec() < _jam_until_ms:
		_say(peer, "The cabinets are jammed on somebody. Give it a second.")
		return
	var r := room()
	var old := open_aisle
	var squeezed: Array = []
	for n: Node in get_tree().get_nodes_in_group("players"):
		var pl := n as Player
		if pl.peer_id != ladder_peer and r.in_aisle(pl.global_position, old):
			squeezed.append(pl.peer_id)
	open_aisle = aisle
	last_squeezed = squeezed
	if not squeezed.is_empty():
		jam_aisle = old
		_jam_until_ms = Time.get_ticks_msec() + int(STUCK_S * 1000)
		var exit_at := r.aisle_mouth(old)
		for p: int in squeezed:
			_c_stuck.rpc_id(p, STUCK_S, exit_at, Net.display_name(peer))
	_sync()
	for p: int in _viewers_now():
		_push(p, false)


func _process(_delta: float) -> void:
	if jam_aisle != -1 and multiplayer.has_multiplayer_peer() and multiplayer.is_server() and Time.get_ticks_msec() >= _jam_until_ms:
		jam_aisle = -1
		_sync()


## The rolling ladder: one rider. It always stands in the open aisle.
func host_ladder(peer: int) -> void:
	if not multiplayer.is_server() or not _in_room(peer):
		return
	if ladder_peer == peer:
		ladder_peer = 0
		_c_perch.rpc_id(peer, false, room().aisle_mouth(open_aisle))
	elif ladder_peer == 0:
		ladder_peer = peer
		_c_perch.rpc_id(peer, true, Vector3.ZERO)
	else:
		_say(peer, "Someone's already up there. The ladder is a one-detective ladder.")
		return
	_sync()
	if _active() and host_viewer_ok(peer):
		_push(peer, false)


func host_pick(peer: int, aisle: int, shelf: int, box: int) -> void:
	if not _active() or not host_viewer_ok(peer) or not _in_room(peer):
		return
	if aisle < 0 or aisle > 2 or shelf < 0 or shelf > 2 or box < 0 or box > 2:
		return
	if file_found:
		_last[peer] = "Already found. The file went to the %s." % _holder_name()
		_push(peer, false)
		return
	if aisle != open_aisle or aisle == jam_aisle:
		_last[peer] = "That aisle is shut. Crank it open first."
		_push(peer, false)
		return
	if shelf == TOP_SHELF and ladder_peer != peer:
		_last[peer] = "The top shelf is way up there. Climb the rolling ladder first."
		_push(peer, false)
		return
	if Time.get_ticks_msec() < int(_lock_ms.get(peer, 0)):
		return
	Activity.note(self, peer, "room")
	var boxes: Array = _ar["boxes"]
	var code := str(boxes[box])
	if AISLES[aisle] == str(_ar["aisle"]) and shelf == shelf_of(str(_ar["date"])) and code == str(_ar["box"]):
		file_found = true
		_last[peer] = "FOUND IT. Box %s, filed %s. The file went to the %s's station." % [code, _ar["date"], _holder_name()]
		_sync()
		_inv()._unlock(str(_ar["unlocks"]), false)
		_c_box.rpc(false)
	else:
		picks_seen += 1
		_lock_ms[peer] = Time.get_ticks_msec() + int(WRONG_LOCK_S * _director().wait_scale() * Assist.factor(self, "archive") * 1000)  # P14-04
		var h := absi(hash([_gag_seed, aisle, shelf, box]))
		if h % 3 == 0:
			gags_seen += 1
			var g := (h / 3) % GAGS.size()
			_last[peer] = "MISFILED! Box %s holds %s. Not your file." % [code, GAGS[g]]
			var dist := _director().distractions()
			if g == FAN_MAIL and dist:
				dist.host_intercom("Put that box back. Those letters are... research. Personal research.")
			_c_box.rpc(true)
		else:
			_last[peer] = "Box %s, %s shelf: %s. Not your file." % [code, SHELF_NAMES[shelf], DULL[(h / 3) % DULL.size()]]
			_c_box.rpc(false)
	_push(peer, false)


func _holder_name() -> String:
	return Roles.NAMES[AISLE_ROLES[str(_ar["aisle"])]]


func _viewers_now() -> Array:
	if not _active():
		return []
	var r := room()
	return r.host_viewers().filter(func(p: int) -> bool: return views_sent.has(p)) if r else []


func _say(peer: int, text: String) -> void:
	if _active() and host_viewer_ok(peer):
		_last[peer] = text
		_push(peer, false)
	else:
		_c_say.rpc_id(peer, text)


func _push(peer: int, open_ui: bool) -> void:
	## The search screen: aisle names, shelf dates, box codes and this player's last result. Never the answer.
	var v := {
		"open": open_ui, "aisles": AISLE_NAMES.duplicate(), "shelves": SHELVES.duplicate(), "boxes": (_ar["boxes"] as Array).duplicate(),
		"open_aisle": open_aisle, "jammed": jam_aisle, "on_ladder": ladder_peer == peer, "found": file_found,
		"last": str(_last.get(peer, "")), "lock_s": maxf(0.0, (int(_lock_ms.get(peer, 0)) - Time.get_ticks_msec()) / 1000.0),
	}
	views_sent[peer] = int(views_sent.get(peer, 0)) + 1
	_c_view.rpc_id(peer, v)


func _sync() -> void:
	_c_public.rpc(open_aisle, jam_aisle, ladder_peer, file_found)


# --- P16: rejoin, resume (late joiners already get the public state in _ready) --------------------

func host_rekey(old: int, new: int) -> void:
	for d: Dictionary in [_lock_ms, _last]:
		if d.has(old):
			d[new] = d[old]
			d.erase(old)
	views_sent.erase(old)


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	return {"aisle": open_aisle, "found": file_found, "seed": _gag_seed}


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	open_aisle = int(s["aisle"])
	file_found = bool(s["found"])
	_gag_seed = int(s["seed"])
	_sync()


# --- host -> clients ------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_public(aisle: int, jam: int, ladder: int, found: bool) -> void:
	open_aisle = aisle
	jam_aisle = jam
	ladder_peer = ladder
	file_found = found
	public_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_view(v: Dictionary) -> void:
	view = v
	view_changed.emit(v)


@rpc("authority", "call_local", "reliable")
func _c_box(gag: bool) -> void:
	box_opened.emit(gag)


@rpc("authority", "call_local", "reliable")
func _c_say(text: String) -> void:
	_director().toast.emit(text)


@rpc("authority", "call_local", "reliable")
func _c_stuck(seconds: float, exit_at: Vector3, by: String) -> void:
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	if me:
		me.get_stuck(seconds, exit_at)
	_director().toast.emit("SQUISHED! %s cranked the cabinets shut on you. Hold still for %d seconds..." % [by, int(seconds)])


@rpc("authority", "call_local", "reliable")
func _c_perch(on: bool, exit_at: Vector3) -> void:
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	var r := room()
	if me == null or r == null:
		return
	if on:
		me.perch = r.ladder_top
	else:
		me.perch = null
		me.global_position = exit_at
