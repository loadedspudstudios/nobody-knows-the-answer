class_name Icons
## P17-04: little ink-and-paper signs drawn from SVG at run time, so they look the same on every machine (emoji don't).

const SIZE: int = 64
const HEAD: String = "<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
const SPEAKER: String = "<path d='M10 25 H20 L34 13 V51 L20 39 H10 Z' fill='#f7f2e3' stroke='#17171c' stroke-width='5' stroke-linejoin='round'/>"
const SHAPES: Dictionary = {
	"talk": "<path d='M42 23 Q48 32 42 41 M50 16 Q61 32 50 48' fill='none' stroke='#17171c' stroke-width='11' stroke-linecap='round'/><path d='M42 23 Q48 32 42 41 M50 16 Q61 32 50 48' fill='none' stroke='#8fd694' stroke-width='5' stroke-linecap='round'/>",
	"unheard": "<path d='M43 23 L59 41 M59 23 L43 41' stroke='#17171c' stroke-width='12' stroke-linecap='round'/><path d='M43 23 L59 41 M59 23 L43 41' stroke='#ff7a5c' stroke-width='6' stroke-linecap='round'/>",
}

const INK: String = "#2e211c"
const HAND: String = "#f6c667"
## P28: emote signs. Each is a list of shapes: strokes [x1, y1, x2, y2, ...] in one width, circles [x, y, r] and raw svg.
const FACE: Array = ["o", HAND, [32, 34, 22]]
const EMOTES: Dictionary = {
	"wave": [["l", HAND, 8, [22, 30, 20, 14], [31, 28, 31, 9], [40, 30, 42, 14], [16, 44, 9, 32]], ["l", HAND, 24, [30, 40, 33, 44]], ["l", "#ffffff", 3, [51, 20, 55, 27, 54, 35], [58, 14, 62, 25, 61, 38]]],
	"clap": [["l", HAND, 17, [23, 46, 31, 22]], ["l", HAND, 17, [42, 46, 34, 22]], ["l", HAND, 6, [17, 38, 14, 28], [47, 38, 50, 28]], ["l", "#ffffff", 4, [32, 3, 32, 8], [18, 6, 21, 11], [46, 6, 43, 11]]],
	"facepalm": [FACE, ["l", INK, 4, [24, 48, 32, 45, 40, 48]], ["l", "#e9a94a", 7, [22, 34, 20, 18], [30, 32, 30, 15], [38, 33, 40, 18]], ["l", "#e9a94a", 18, [28, 38, 36, 38]], ["l", "#e9a94a", 11, [44, 44, 54, 58]]],
	"guns": [["l", HAND, 9, [26, 26, 54, 26], [24, 26, 22, 10]], ["l", HAND, 20, [20, 34, 24, 36]], ["l", HAND, 13, [22, 40, 19, 53]], ["l", "#ffffff", 4, [59, 14, 61, 11], [61, 26, 63, 26], [59, 38, 61, 41]]],
	"point": [["l", HAND, 9, [26, 32, 54, 32]], ["l", HAND, 22, [18, 36, 24, 38]], ["l", "#e0533d", 7, [48, 6, 48, 16]], ["o", "#e0533d", [48, 23, 3]]],
	"shrug": [["l", HAND, 8, [13, 48, 6, 36], [51, 48, 58, 36]], ["o", HAND, [32, 30, 18]], ["l", INK, 4, [25, 40, 39, 36], [22, 21, 28, 19], [36, 19, 42, 21]], ["o", INK, [26, 29, 2]], ["o", INK, [38, 29, 2]]],
	"salute": [FACE, ["o", INK, [25, 36, 2.5]], ["o", INK, [39, 36, 2.5]], ["l", INK, 4, [25, 46, 39, 46]], ["l", "#e9a94a", 9, [38, 22, 57, 14], [57, 15, 60, 34]]],
	"gasp": [FACE, ["o", "#ffffff", [23, 29, 6]], ["o", "#ffffff", [41, 29, 6]], ["o", INK, [23, 29, 2.5]], ["o", INK, [41, 29, 2.5]], ["o", INK, [32, 45, 6]]],
	"dance": [["l", "#8fd694", 5, [22, 48, 22, 16, 50, 10, 50, 42]], ["o", "#8fd694", [16, 49, 8]], ["o", "#8fd694", [44, 43, 8]]],
	"five": [["l", HAND, 8, [23, 30, 21, 13], [32, 28, 32, 8], [41, 30, 43, 13], [16, 44, 9, 33]], ["l", HAND, 25, [31, 42, 34, 46]]],
	"slap": [["l", "#f1b040", 6, [32, 6, 32, 16], [10, 14, 17, 21], [54, 14, 47, 21], [5, 36, 14, 36], [59, 36, 50, 36]], ["l", HAND, 14, [24, 54, 30, 32]], ["l", HAND, 14, [41, 54, 35, 32]]],
	"hanging": [FACE, ["o", INK, [24, 32, 2.5]], ["o", INK, [40, 32, 2.5]], ["l", INK, 4, [24, 48, 32, 43, 40, 48]], ["l", "#5fa8e8", 7, [45, 40, 45, 46]]],
}

static var _cache: Dictionary = {}


## P28: the sign for an emote, in yellow with a dark line round it.
static func emote(icon: String) -> Texture2D:
	var key := "emote:" + icon
	if not _cache.has(key):
		var svg := ""
		for shape: Array in EMOTES[icon]:
			for pass_no: int in 2:  # the dark line goes under everything of its own shape
				var colour: String = INK if pass_no == 0 else shape[1]
				if shape[0] == "o":
					var c: Array = shape[2]
					svg += "<circle cx='%s' cy='%s' r='%s' fill='%s'/>" % [c[0], c[1], float(c[2]) + (0.0 if pass_no == 1 or shape[1] == INK else 3.0), colour]
				else:
					for pts: Array in shape.slice(3):
						svg += "<polyline points='%s' fill='none' stroke='%s' stroke-width='%s' stroke-linecap='round' stroke-linejoin='round'/>" % [
							" ".join(pts.map(func(v: Variant) -> String: return str(v))), colour, float(shape[2]) + (6.0 if pass_no == 0 and shape[1] != INK else 0.0)]
		var img := Image.new()
		img.load_svg_from_string(HEAD.replace("width='64' height='64'", "width='128' height='128'").replace("'0 0 64 64'", "'-5 -4 74 74'") + svg + "</svg>")
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


static func texture(icon: String) -> Texture2D:
	if not _cache.has(icon):
		var img := Image.new()
		img.load_svg_from_string(HEAD + SPEAKER + str(SHAPES[icon]) + "</svg>")
		_cache[icon] = ImageTexture.create_from_image(img)
	return _cache[icon]
