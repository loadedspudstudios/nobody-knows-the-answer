class_name PerfBudget
## P6-11: cheap wins applied once after the office is built.
## - Small static clutter (desk toys, keyboards, labels, tape strips) casts no shadow and fades out past
##   FAR_M, so the 2-split sun shadow and the main pass skip it from across the room.
## - Tiny meshes lose the outline overlay (it is under a pixel wide there anyway), saving a draw call each.
## Interactive things (players, props you can pick up, printed sheets, the board) are never touched.

const SMALL_M: float = 0.45  # largest AABB side that counts as clutter
const TINY_M: float = 0.12  # no outline below this
const FAR_M: float = 11.0
const SMALL_TEXT_M: float = 0.06  # Label3D line height below which text is unreadable far away
const SKIP_GROUPS: Array[StringName] = [&"players", &"props", &"sheets"]

static var stats: Dictionary = {}


static func apply(root: Node) -> Dictionary:
	stats = {"no_shadow": 0, "far_fade": 0, "no_outline": 0}
	_walk(root)
	return stats


static func _walk(n: Node) -> void:
	for g: StringName in SKIP_GROUPS:
		if n.is_in_group(g):
			return
	if n is InvestigationBoard or n is Player:
		return
	if n is Label3D:
		var l := n as Label3D
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if l.font_size * l.pixel_size < SMALL_TEXT_M:
			_fade(l)
	elif n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh and mi.visible:
			var size := mi.get_aabb().size * mi.global_transform.basis.get_scale()
			var big := maxf(size.x, maxf(size.y, size.z))
			if big < SMALL_M:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				stats["no_shadow"] += 1
				_fade(mi)
			if big < TINY_M and mi.material_overlay:
				mi.material_overlay = null
				stats["no_outline"] += 1
	for c: Node in n.get_children():
		_walk(c)


static func _fade(g: GeometryInstance3D) -> void:
	g.visibility_range_end = FAR_M
	g.visibility_range_end_margin = 1.0
	g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	stats["far_fade"] += 1
