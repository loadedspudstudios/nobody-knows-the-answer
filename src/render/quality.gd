class_name Quality
## P17-07: the three quality presets. High is the look the art was made for; Medium drops the most expensive screen
## effect; Low also drops shadows and glow. Every preset keeps the toon shading, outlines and lights, so nobody loses
## information. Re-applied whenever a setting changes and once the office is built.

const NAMES: Array[String] = ["Low", "Medium", "High"]


static func apply(tree: SceneTree, level: int, scale_3d: float) -> void:
	var root := tree.root
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale_3d < 0.99 and RenderingServer.get_current_rendering_method() == "forward_plus" \
		else Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = scale_3d
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][level], true)
	for n: Node in tree.get_nodes_in_group("quality_env"):
		var env := (n as WorldEnvironment).environment
		env.ssao_enabled = level == 2
		env.glow_enabled = level >= 1
	for n: Node in tree.get_nodes_in_group("quality_sun"):
		(n as DirectionalLight3D).shadow_enabled = level >= 1
