class_name Assist
extends Node
## Phase 14 (P14-04): assist actions. A second player can help someone else's dig or room task to make it faster:
## read out numbers at a teammate's station, hold the UV lamp at the lab bench, read out timestamps at the CCTV
## console, or steady the rolling ladder in the Archive. While the helper stays close, the task's wrong-pick waits
## (and dig delays) are halved. No task ever *needs* two players: helping only shortens waits. Built on the printer
## jam's helper pattern (two people mashing clear it twice as fast).
##
## Host-authoritative. A helper never receives the task's data: they get a toast and the speed-up, nothing else.
## Ghosts can't help, and you can't help yourself.

signal changed  # public: which tasks have a helper (for prompts)

const FACTOR: float = 0.5
const STAY_RANGE: float = 3.0  # walk further than this from the task and the help stops
const OFFER_RANGE: float = 3.0  # the person being helped must be this close to the task
const TASKS: Dictionary = {
	"lab": ["Hold the UV lamp", Roles.FORENSIC],
	"cctv": ["Read out timestamps", Roles.INTEL],
	"archive": ["Steady the ladder", ""],
}

# --- public (every peer) ---
var helping: Dictionary = {}  # task -> [helper peer, target peer]

# --- host only ---
var _at: Dictionary = {}  # task -> world position of the fixture
var _check_ms: int = 0


func _director() -> Director:
	return get_parent().get_node("Director") as Director


static func of(n: Node) -> Assist:
	var o := n.get_tree().get_first_node_in_group("office") if n.is_inside_tree() else null
	return o.get_node_or_null("Assist") as Assist if o else null


static func factor(n: Node, task: String) -> float:
	## How much a task's waits are scaled right now (1.0, or 0.5 with a helper). Host side.
	var a := of(n)
	return FACTOR if a and a.helping.has(task) else 1.0


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


static func verb(task: String) -> String:
	if task.begins_with("station:"):
		return "Read out numbers"
	return str(TASKS.get(task, ["Help"])[0])


static func task_role(task: String) -> String:
	if task.begins_with("station:"):
		return task.trim_prefix("station:")
	return str(TASKS.get(task, ["", ""])[1])


static func helpee(tree: SceneTree, task: String, at: Vector3, helper: int) -> int:
	## Who a helper standing here would help: the nearest other role holder working this task. Works on any peer
	## (positions and roles are public), so prompts and the host agree. 0 = nobody.
	var o := tree.get_first_node_in_group("office")
	var d: Director = o.get_node_or_null("Director") as Director if o else null
	if d == null or Session.state != Session.State.INVESTIGATION:
		return 0
	if d.is_ghost(helper) or (d.roles.get(helper, []) as Array).is_empty():
		return 0
	var role := task_role(task)
	if task == "archive":
		var ar := o.get_node_or_null("Archive") as Archive
		return ar.ladder_peer if ar and ar.ladder_peer != 0 and ar.ladder_peer != helper else 0
	if role in d.roles.get(helper, []):
		return 0  # it's your own task: just do it
	var best := 0
	var best_d := OFFER_RANGE
	for peer: int in d.roles:
		if peer == helper or not (role in d.roles[peer]):
			continue
		var p := Player.find(tree, peer)
		if p and flat(p.global_position, at) <= best_d:
			best = peer
			best_d = flat(p.global_position, at)
	return best


func prompt(task: String, at: Vector3, helper: int) -> String:
	## Client prompt for a fixture: "" when there's nobody to help here.
	var who := helpee(get_tree(), task, at, helper)
	if who == 0:
		return ""
	var h: Array = helping.get(task, [])
	if not h.is_empty() and int(h[0]) == helper:
		return "%s for %s (helping: their waits are halved)" % [verb(task), Net.display_name(who)]
	if not h.is_empty():
		return "%s is already helping %s" % [Net.display_name(int(h[0])), Net.display_name(who)]
	return "[E] %s for %s (help)" % [verb(task), Net.display_name(who)]


# --- host ---------------------------------------------------------------------------------

func host_offer(helper: int, task: String, at: Vector3) -> bool:
	if not multiplayer.is_server() or Session.state != Session.State.INVESTIGATION or helping.has(task):
		return false
	var who := helpee(get_tree(), task, at, helper)
	var p := Player.find(get_tree(), helper)
	if who == 0 or p == null or flat(p.global_position, at) > STAY_RANGE:
		return false
	helping[task] = [helper, who]
	_at[task] = at
	_c_helping.rpc(helping)
	var inv := get_parent().get_node("Investigation") as Investigation
	inv._c_toast.rpc_id(helper, "You're helping %s: %s. Their waits are halved while you stay close." % [Net.display_name(who), verb(task).to_lower()])
	inv._c_toast.rpc_id(who, "%s is helping you (%s). Wrong picks cost half the wait." % [Net.display_name(helper), verb(task).to_lower()])
	Activity.note(self, helper, "assist")
	var act := Activity.of(self)
	if act:
		act.host_focus(helper, "assist", true)
	return true


func host_clear() -> void:
	for task: String in helping.keys():
		_drop(task)


func _drop(task: String) -> void:
	var h: Array = helping.get(task, [])
	helping.erase(task)
	_at.erase(task)
	var act := Activity.of(self)
	if act and not h.is_empty():
		act.host_focus(int(h[0]), "assist", false)
	_c_helping.rpc(helping)


func _process(_delta: float) -> void:
	if helping.is_empty() or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var now := Time.get_ticks_msec()
	if now < _check_ms:
		return
	_check_ms = now + 250
	for task: String in helping.keys():
		var h: Array = helping[task]
		var p := Player.find(get_tree(), int(h[0]))
		var still := Session.state == Session.State.INVESTIGATION and p != null and flat(p.global_position, _at[task]) <= STAY_RANGE
		still = still and helpee(get_tree(), task, _at[task], int(h[0])) == int(h[1])
		if not still:
			_drop(task)


@rpc("authority", "call_local", "reliable")
func _c_helping(h: Dictionary) -> void:
	helping = h
	changed.emit()
