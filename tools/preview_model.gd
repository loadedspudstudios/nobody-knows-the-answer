extends SceneTree
## P0-11 model pipeline step 6 ("In your game"): renders one prop glb exactly as the game draws it
## (Toon materials, outline, office lighting) on a floor patch, framed 3/4 from the front (-Y in Blender = +Z here).
##
##   godot --rendering-method forward_plus --resolution 512x512 -s tools/preview_model.gd -- --model=PROP_Microscope --out=/tmp/x.png
## Headless Linux: wrap in xvfb-run and use lavapipe (docs/06_Model_Pipeline.md). Run `godot --headless --import` first
## for a new or rebuilt glb.

func _initialize() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var model_name: String = args.get("model", "PROP_Mug")
	var out: String = args.get("out", "user://preview.png")
	var root3d := Node3D.new()
	get_root().add_child(root3d)
	var env := Environment.new()  # same look as Office._build_environment()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.38, 0.46)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.82, 0.96)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	root3d.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.88, 0.74)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_opacity = 0.75
	root3d.add_child(sun)
	var m: Node3D = Toon.model(model_name)
	root3d.add_child(m)
	var aabb := _aabb(m, Transform3D.IDENTITY)
	var r: float = maxf(aabb.size.length(), 0.05)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 3.0, r * 3.0)
	floor_mi.mesh = pm
	floor_mi.material_override = Palette.mat("darkwood")
	Toon.apply(floor_mi)
	floor_mi.position.y = aabb.position.y - 0.001
	root3d.add_child(floor_mi)
	var cam := Camera3D.new()
	cam.fov = 35.0
	var centre := aabb.get_center()
	root3d.add_child(cam)
	cam.look_at_from_position(centre + Vector3(0.75, 0.6, 1.0).normalized() * r * 2.0, centre)
	for i: int in 8:
		await process_frame
	var img := get_root().get_texture().get_image()
	img.save_png(out)
	print("PREVIEW ", model_name, " -> ", out)
	quit()


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var box := AABB()
	var first := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		box = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c: Node in n.get_children():
		var b := _aabb(c, t)
		if b.size == Vector3.ZERO:
			continue
		box = b if first else box.merge(b)
		first = false
	return box
