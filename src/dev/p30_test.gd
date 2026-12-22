class_name P30Test
extends Node
## P30 look check: a short tour of the office for comparing against docs/img/style_target_v2.png.
##   -- --host --screenshot=/tmp/x --style_shots


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func shots(prefix: String, snap: Callable) -> void:
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	# People standing around in every outfit, the way the wardrobe dresses them.
	var line := Node3D.new()
	get_tree().current_scene.add_child(line)
	for i: int in 3:
		var v := CharacterLook.instantiate()
		CharacterLook.apply(v, {"hat": i, "outfit": [2, 1, 0][i], "face": i, "neck": i, "pants": i, "shoes": i, "skin": i, "hair": i})
		v.position = Vector3(1.6 + i * 1.1, 0, 3.4)
		v.rotation.y = 0.2 - i * 0.2
		line.add_child(v)
	var views: Array[Array] = [
		["people", Vector3(2.7, 0.05, 6.2), 0.0, -0.12],
		["island", Vector3(-2.6, 0.05, 3.4), -0.75, -0.12],
		["logo", Vector3(4.6, 0.05, 1.6), -1.75, -0.03],
		["desk", Vector3(-5.0, 0.05, 4.2), 0.45, -0.25],
		["overview", Vector3(-8.8, 0.05, 6.0), -0.95, -0.12],
	]
	for v: Array in views:
		p.global_position = v[1]
		p.set("_yaw", v[2])
		p.set("_pitch", v[3])
		await _wait(0.5)
		await snap.call("%s_style_%s.png" % [prefix, v[0]])
	line.queue_free()
