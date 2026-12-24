class_name P34Test
extends Node
## Phase 34 checks: the answer on the Supervisor's window reaches only the Lead, the third paper needs the three-second
## hold, and the pages after the verdict come in the right order. --p34_shots takes the pictures. On every peer.

var _saw: Array = []  # client: [fields, was I the Lead, what I could read]
var _watching: Investigation


func _scene() -> Node:
	return get_tree().current_scene


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _process(_delta: float) -> void:
	if _watching or _scene() == null or _scene().get_node_or_null("Investigation") == null:
		return
	_watching = _inv()
	_watching.taped_changed.connect(func() -> void:
		_saw.append([_watching.taped.duplicate(), Roles.LEAD in (_scene().get_node("Director") as Director).my_roles(), _watching.taped_picks.duplicate()]))


## Host, who is the Lead: two answers up, one changed, and the third refused without the hold.
func window(inv: Investigation, picks: Dictionary) -> Dictionary:
	var out := {}
	var other := str((inv._tokens["who"] as Dictionary).keys().filter(func(t: String) -> bool: return t != picks["who"])[0])
	inv.request_tape("who", other)
	inv.request_tape("how", picks["how"])
	inv.request_tape("who", picks["who"])
	await _wait(0.3)
	out["p34_an_answer_can_be_changed"] = inv.taped.size() == 2 and inv.taped_picks == {"who": picks["who"], "how": picks["how"]}
	inv.request_tape("why", picks["why"])
	inv.request_tape("how", "nonsense")
	await _wait(0.2)
	out["p34_the_third_needs_the_hold"] = inv.taped.size() == 2 and not inv.submitted and inv.taped_picks["how"] == picks["how"]
	var snap := inv.host_snapshot({})
	out["p34_snapshot_keeps_the_answer_not_the_token"] = snap["taped"]["who"] == inv._case["solution"]["who"] and not JSON.stringify(snap["taped"]).contains(str(picks["who"]))
	var spots := get_tree().get_nodes_in_group("answer_spots")
	out["p34_three_places_on_the_window"] = spots.size() == 3 and spots.filter(func(s: AnswerSpot) -> bool: return s._sheet.visible).size() == 2
	var me := Player.find(get_tree(), 1)
	out["p34_the_last_one_says_so"] = spots.any(func(s: AnswerSpot) -> bool: return s.field == "why" and s.get_prompt(me).contains("hands it all in"))
	return out


## Client: everybody sees that papers went up; nobody but the Lead can read them.
func outside() -> Dictionary:
	return {
		"p34_everyone_sees_the_papers": _saw.any(func(s: Array) -> bool: return (s[0] as Array).size() == 2) and _saw.any(func(s: Array) -> bool: return (s[0] as Array).size() == 3),
		"p34_only_the_lead_can_read_them": _saw.all(func(s: Array) -> bool: return s[1] or (s[2] as Dictionary).is_empty()),
	}


# --- screenshots -------------------------------------------------------------------------------------

func _stand(at: Vector3, target: Vector3) -> void:
	var p := Player.find(get_tree(), 1)
	p.global_position = at
	var look := target - (at + Vector3(0, 1.45, 0))
	p.set("_yaw", atan2(-look.x, -look.z))
	p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))


## The empty window, two papers up, and the screens for them. Needs a running case.
func window_shots(prefix: String, snap: Callable) -> void:
	var inv := _inv()
	var ui := _scene().get_node("AnswerUI") as AnswerUI
	var spots := get_tree().get_nodes_in_group("answer_spots")
	var mid := (spots[1] as Node3D).global_position
	_stand(Vector3(mid.x - 2.3, 0.05, mid.z + 0.5), mid - Vector3(0, 0.1, 0))
	await _wait(0.8)
	await snap.call(prefix + "_window_empty.png")
	ui.open("who")
	ui.set("_pick", str(inv.accusation_options["who"][0][0]))
	ui.call("_lay_out")
	await _wait(0.6)
	await snap.call(prefix + "_window_who.png")
	ui.close()
	for f: String in ["who", "how"]:
		inv.request_tape(f, str(inv.accusation_options[f][0][0]))
	await _wait(0.7)
	await snap.call(prefix + "_window_two.png")
	ui.open("why")
	ui.set("_pick", str(inv.accusation_options["why"][0][0]))
	ui.call("_lay_out")
	await _wait(0.5)
	await snap.call(prefix + "_window_last.png")
	ui.close()


## The verdict itself, green and red. No case needed.
func verdict_shots(prefix: String, snap: Callable) -> void:
	var c: Dictionary = (_scene().get_node("Director") as Director)._cases["case_01"]
	get_viewport().disable_3d = true  # only the desk, so a slow machine gets enough frames
	for solved: bool in [true, false]:
		var said := CaseLibrary.solution_text(c)
		var v := VerdictScene.play(_scene(), {"solved": solved, "chosen": {"who": said["who"], "how": said["how"], "why": said["why"]}})
		var from := Time.get_ticks_msec()
		while is_instance_valid(v):
			await _wait(0.25)
			await snap.call("%s_%s_%04d.png" % [prefix, "solved" if solved else "failed", Time.get_ticks_msec() - from])


## The window, then a whole ending: photo, front page.
func shots(prefix: String, snap: Callable) -> void:
	var d := _scene().get_node("Director") as Director
	var ui := _scene().get_node("LobbyUI")
	ui.call("_close_resume")
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t.merge({"panel": 0.2, "group": 0.2, "briefing": 0.6, "swap": 0.2, "investigation": 900.0, "results": 600.0, "stickers": 0.1}, true)
	d.request_propose("case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.6)
	await window_shots(prefix, snap)
	var inv := _inv()
	var picks := {}
	for field: String in AnswerSpot.FIELDS:
		for token: String in inv._tokens[field]:
			if inv._tokens[field][token] == inv._case["solution"][field]:
				picks[field] = token
	inv._submit(1, picks)
	await _wait(1.0)
	(ui.get("_verdict") as VerdictScene).skip()
	await _wait(1.0)
	await snap.call(prefix + "_photo.png")
	ui.call("turn_page")
	await _wait(1.6)
	await snap.call(prefix + "_front.png")
