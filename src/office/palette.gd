class_name Palette
## Shared colours. P30: the source for every texture: after changing one, run `python3 tools/make_textures.py` and the
## models and rooms follow (docs/08_Art_Style.md). art/scripts/nkta_helpers.py keeps the same values for Blender.

const COLORS: Dictionary = {
	"beige": Color(0.93, 0.82, 0.64),
	"mint": Color(0.56, 0.77, 0.62),
	"coral": Color(0.87, 0.43, 0.31),
	"mustard": Color(0.95, 0.71, 0.25),
	"blue": Color(0.30, 0.50, 0.82),
	"wood": Color(0.74, 0.46, 0.25),
	"offwhite": Color(0.98, 0.94, 0.86),
	"charcoal": Color(0.26, 0.24, 0.25),
	"cork": Color(0.80, 0.57, 0.35),
	"floor": Color(0.70, 0.52, 0.38),
	"wall": Color(0.86, 0.74, 0.65),
	"glass": Color(0.70, 0.88, 0.95, 0.35),
	"khaki": Color(0.77, 0.61, 0.41),
	"red": Color(0.78, 0.17, 0.16),
	# Phase 6 (same values as the Blender palette)
	"darkwood": Color(0.45, 0.27, 0.16),
	"gold": Color(0.93, 0.69, 0.27),
	"plant": Color(0.37, 0.61, 0.25),
	"navy": Color(0.22, 0.33, 0.54),
	"steel": Color(0.53, 0.58, 0.64),
	"cream": Color(0.95, 0.86, 0.73),
	"carpet": Color(0.74, 0.55, 0.42),
	"black": Color(0.15, 0.14, 0.16),
	"ceiling": Color(0.50, 0.40, 0.38),  # ceiling tiles (darker than the walls so lamps don't blow it out)
	"wainscot": Color(0.52, 0.39, 0.35),
	"roomwall": Color(0.82, 0.71, 0.64),  # P9-03 side-room upper walls (cool lavender grey, from the references)
	# P6-13 / Phase 9 swatches (also in the Blender palette)
	"sky": Color(0.66, 0.83, 0.91),
	"slate": Color(0.53, 0.49, 0.49),
	"white": Color(0.95, 0.93, 0.90),  # P6-12 lower wall band (slate lavender, from the reference rooms)
}
## Player colors (cursor, name tag, ping): one per seat in a 4-player party.
const PLAYER_COLORS: Array[Color] = [
	Color(0.96, 0.49, 0.42), Color(0.42, 0.58, 0.93), Color(0.60, 0.86, 0.74), Color(0.95, 0.76, 0.25),
]
## Only ever add to the end: saved looks store the index. The first three belong to the mugshots and models too.
const SKIN: Array[Color] = [Color(0.96, 0.76, 0.60), Color(0.85, 0.58, 0.39), Color(0.47, 0.30, 0.20),
	Color(0.99, 0.87, 0.77), Color(0.93, 0.70, 0.52), Color(0.78, 0.60, 0.40), Color(0.71, 0.46, 0.29), Color(0.59, 0.38, 0.25), Color(0.33, 0.20, 0.14),
	Color(0.47, 0.74, 0.32), Color(0.62, 0.42, 0.80), Color(0.36, 0.60, 0.90), Color(0.97, 0.55, 0.70), Color(0.97, 0.55, 0.18), Color(0.98, 0.84, 0.28),
	Color(0.85, 0.22, 0.20), Color(0.36, 0.78, 0.74), Color(0.66, 0.68, 0.72)]
const HAIR: Array[Color] = [Color(0.14, 0.11, 0.10), Color(0.45, 0.29, 0.17), Color(0.85, 0.45, 0.20),
	Color(0.93, 0.76, 0.42), Color(0.72, 0.72, 0.73), Color(0.95, 0.47, 0.66), Color(0.30, 0.55, 0.88), Color(0.45, 0.72, 0.36)]

## P30: big plain surfaces get a seamless painted texture, laid on in metres: name -> [texture, metres per repeat].
const SURFACES: Dictionary = {"carpet": ["planks", 2.0], "cream": ["plaster", 3.0], "roomwall": ["roomwall", 3.0], "wainscot": ["panel", 1.0],
	"ceiling": ["ceiling", 2.0], "cork": ["cork", 1.0]}

static var _cache: Dictionary = {}


static func mat(name: String) -> StandardMaterial3D:
	if _cache.has(name):
		return _cache[name]
	var m := StandardMaterial3D.new()
	var c: Color = COLORS.get(name, Color.MAGENTA)
	m.albedo_color = c
	m.roughness = 0.85
	if SURFACES.has(name):
		surface(m, SURFACES[name][0], SURFACES[name][1])
	elif Toon.SWATCHES.has(name):  # a box in a plain swatch wears a piece of the same painted tile the models use
		var i := Toon.SWATCHES.find(name)
		m.albedo_color = Color.WHITE
		m.albedo_texture = Toon.ATLAS
		m.uv1_scale = Vector3(0.105, 0.21, 1.0)
		m.uv1_offset = Vector3((i % 8 + 0.08) / 8.0, (i / 8 + 0.08) / 4.0, 0.0)
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Toon.toonify(m)  # P6-01
	_cache[name] = m
	return m


## Lay a seamless texture from assets/textures over a material, by world position, one repeat every `metres`.
static func surface(m: StandardMaterial3D, file: String, metres: float) -> void:
	m.albedo_color = Color.WHITE
	m.albedo_texture = load("res://assets/textures/surf_%s.png" % file) as Texture2D
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = Vector3.ONE / metres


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
