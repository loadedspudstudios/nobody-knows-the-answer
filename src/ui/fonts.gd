class_name Fonts
## P29-02/03: the typefaces of the paper and computer look (docs/07_Evidence_Style.md).
## They are drawn as distance fields, so a screen scaled up to 1080p or 4K keeps crisp letters.
## Licences sit next to the files in assets/ui/fonts (Patrick Hand, VT323 and Abril Fatface: OFL, Special Elite: Apache 2.0).

const DIR: String = "res://assets/ui/fonts/%s.ttf"

const EXTRA: String = "·–—‘’“”…•°é"

static var _cache: Dictionary = {}
static var _warmed: bool = false
static var _task: int = -1


## Work out every letter's shape ahead of time, on a background thread. Done on first use instead, it froze every
## player for about a second when the first case file opened. Safe to call more than once.
static func warm() -> void:
	if _warmed:
		return
	_warmed = true
	_task = WorkerThreadPool.add_task(_render.bind([typed(), hand(), ui(), terminal(), headline()]), false, "Warm the paper and computer fonts")


## The engine aborts on the way out if a background task was never collected, so Settings calls this when the game closes.
static func finish_warming() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _render(fonts: Array) -> void:
	var codes: Array = range(32, 127)
	for c: String in EXTRA:
		codes.append(c.unicode_at(0))
	for f: FontFile in fonts:
		for code: int in codes:  # one at a time, so the game never waits long for its turn with the font
			f.render_range(0, Vector2i(16, 0), code, code)


## Handwriting: titles and notes on paper.
static func hand() -> Font:
	return _load("PatrickHand-Regular")


## The agency's typewriter: everything official on paper.
static func typed() -> Font:
	return _load("SpecialElite-Regular")


## Green-screen terminal text on the lab and CCTV computers.
static func terminal() -> Font:
	return _load("VT323-Regular")


## Newspaper headlines.
static func headline() -> Font:
	return _load("AbrilFatface-Regular")


## The computers' plain interface font (the engine's default, as a distance field).
static func ui() -> Font:
	if not _cache.has("ui"):
		var base := ThemeDB.fallback_font as FontFile
		if base == null:
			_cache["ui"] = ThemeDB.fallback_font
		else:
			var f := base.duplicate() as FontFile
			f.multichannel_signed_distance_field = true
			_cache["ui"] = f
	return _cache["ui"]


static func _load(file: String) -> Font:
	if not _cache.has(file):
		var src := load(DIR % file) as FontFile
		if src == null:
			return ThemeDB.fallback_font
		var f := src.duplicate() as FontFile
		f.multichannel_signed_distance_field = true
		f.fallbacks = [ThemeDB.fallback_font]  # stars, ticks and arrows
		_cache[file] = f
	return _cache[file]
