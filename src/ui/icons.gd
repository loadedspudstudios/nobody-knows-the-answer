class_name Icons
## P17-04: little ink-and-paper signs drawn from SVG at run time, so they look the same on every machine (emoji don't).

const SIZE: int = 64
const HEAD: String = "<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
const SPEAKER: String = "<path d='M10 25 H20 L34 13 V51 L20 39 H10 Z' fill='#f7f2e3' stroke='#17171c' stroke-width='5' stroke-linejoin='round'/>"
const SHAPES: Dictionary = {
	"talk": "<path d='M42 23 Q48 32 42 41 M50 16 Q61 32 50 48' fill='none' stroke='#17171c' stroke-width='11' stroke-linecap='round'/><path d='M42 23 Q48 32 42 41 M50 16 Q61 32 50 48' fill='none' stroke='#8fd694' stroke-width='5' stroke-linecap='round'/>",
	"unheard": "<path d='M43 23 L59 41 M59 23 L43 41' stroke='#17171c' stroke-width='12' stroke-linecap='round'/><path d='M43 23 L59 41 M59 23 L43 41' stroke='#ff7a5c' stroke-width='6' stroke-linecap='round'/>",
}

static var _cache: Dictionary = {}


static func texture(icon: String) -> Texture2D:
	if not _cache.has(icon):
		var img := Image.new()
		img.load_svg_from_string(HEAD + SPEAKER + str(SHAPES[icon]) + "</svg>")
		_cache[icon] = ImageTexture.create_from_image(img)
	return _cache[icon]
