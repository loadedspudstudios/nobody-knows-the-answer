class_name Palette
## Shared flat colors, same values as art/scripts/nkta_helpers.py. P6-12: these also drive every glb's
## palette strip at runtime (Toon.palette_texture), so retuning a swatch here recolours the models too.

const COLORS: Dictionary = {
	"beige": Color(0.93, 0.86, 0.72),
	"mint": Color(0.60, 0.86, 0.74),
	"coral": Color(0.96, 0.49, 0.42),
	"mustard": Color(0.95, 0.76, 0.25),
	"blue": Color(0.42, 0.58, 0.93),
	"wood": Color(0.58, 0.40, 0.26),
	"offwhite": Color(0.97, 0.96, 0.92),
	"charcoal": Color(0.22, 0.23, 0.28),
	"cork": Color(0.76, 0.58, 0.38),
	"floor": Color(0.55, 0.62, 0.66),
	"wall": Color(0.90, 0.88, 0.80),
	"glass": Color(0.70, 0.88, 0.95, 0.35),
	"khaki": Color(0.78, 0.68, 0.48),
	"red": Color(0.85, 0.15, 0.15),
	# Phase 6 (same values as the Blender palette)
	"darkwood": Color(0.42, 0.27, 0.18),
	"gold": Color(0.93, 0.72, 0.22),
	"plant": Color(0.30, 0.62, 0.36),
	"navy": Color(0.27, 0.34, 0.56),
	"steel": Color(0.52, 0.60, 0.68),
	"cream": Color(0.90, 0.85, 0.75),
	"carpet": Color(0.42, 0.45, 0.54),
	"black": Color(0.13, 0.14, 0.18),
	"ceiling": Color(0.78, 0.76, 0.72),  # ceiling tiles (darker than the walls so lamps don't blow it out)
	"wainscot": Color(0.55, 0.53, 0.60),
	"roomwall": Color(0.76, 0.75, 0.80),  # P9-03 side-room upper walls (cool lavender grey, from the references)
	# P6-13 / Phase 9 swatches (also in the Blender palette)
	"sky": Color(0.70, 0.88, 0.95),
	"slate": Color(0.55, 0.53, 0.60),
	"white": Color(0.92, 0.93, 0.95),  # P6-12 lower wall band (slate lavender, from the reference rooms)
}
## Player colors (cursor, name tag, ping): one per seat in a 4-player party.
const PLAYER_COLORS: Array[Color] = [
	Color(0.96, 0.49, 0.42), Color(0.42, 0.58, 0.93), Color(0.60, 0.86, 0.74), Color(0.95, 0.76, 0.25),
]
const SKIN: Array[Color] = [Color(0.98, 0.84, 0.72), Color(0.84, 0.62, 0.45), Color(0.47, 0.31, 0.21)]
const HAIR: Array[Color] = [Color(0.14, 0.11, 0.10), Color(0.45, 0.29, 0.17), Color(0.85, 0.45, 0.20)]

static var _cache: Dictionary = {}


static func mat(name: String) -> StandardMaterial3D:
	if _cache.has(name):
		return _cache[name]
	var m := StandardMaterial3D.new()
	var c: Color = COLORS.get(name, Color.MAGENTA)
	m.albedo_color = c
	m.roughness = 0.85
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Toon.toonify(m)  # P6-01
	_cache[name] = m
	return m


## A palette swatch by its Blender name (skin_* and hair_* come from SKIN and HAIR).
static func swatch(name: String) -> Color:
	match name:
		"skin_light": return SKIN[0]
		"skin_mid": return SKIN[1]
		"skin_dark": return SKIN[2]
		"hair_dark": return HAIR[0]
		"hair_brown": return HAIR[1]
		"hair_ginger": return HAIR[2]
	return COLORS.get(name, Color.MAGENTA)


static func player_color(index: int) -> Color:
	return PLAYER_COLORS[index % PLAYER_COLORS.size()]
