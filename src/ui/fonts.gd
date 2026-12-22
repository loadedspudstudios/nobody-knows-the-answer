class_name Fonts
## P30-03: the game's typefaces (docs/08_Art_Style.md). Asap Condensed is on every screen; the rest are for one thing each.
## They are drawn as distance fields, so a screen scaled up to 1080p or 4K keeps crisp letters.
## Licences sit next to the files in assets/ui/fonts (Special Elite: Apache 2.0, the others: OFL).

const DIR: String = "res://assets/ui/fonts/%s.ttf"

const EXTRA: String = "·–—‘’“”…•°é"

static var _cache: Dictionary = {}
static var _warmed: bool = false
static var _task: int = -1
static var _symbols: Font = ThemeDB.fallback_font


## Work out every letter's shape ahead of time, on a background thread. Done on first use instead, it froze every
## player for about a second when the first case file opened. Safe to call more than once.
static func warm() -> void:
	if _warmed:
		return
	_warmed = true
	_task = WorkerThreadPool.add_task(_render.bind([typed(), hand(), bold(), scrawl(), press(), ui(), terminal(), headline()]), false, "Warm the paper and computer fonts")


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


## Labels, buttons and small headings.
static func hand() -> Font:
	return _load("AsapCondensed-SemiBold")


## Everything you read in full: facts, statements, printouts.
static func typed() -> Font:
	return _load("AsapCondensed-Medium")


## Titles, name tags and stamps.
static func bold() -> Font:
	return _load("AsapCondensed-Bold")


## Real handwriting: only what a player wrote (the notebook, sticky notes).
static func scrawl() -> Font:
	return _load("PatrickHand-Regular")


## The newspaper's small print.
static func press() -> Font:
	return _load("SpecialElite-Regular")


## Green-screen terminal text on the lab and CCTV computers.
static func terminal() -> Font:
	return _load("VT323-Regular")


## Newspaper headlines.
static func headline() -> Font:
	return _load("AbrilFatface-Regular")


## The computers' interface.
static func ui() -> Font:
	return _load("AsapCondensed-Medium")


## Signs, prompts and anything else that never names a font.
static func set_default() -> void:
	var f := hand()  # first: it falls back to the engine's own font for stars, ticks and arrows
	ThemeDB.get_default_theme().default_font = f
	ThemeDB.fallback_font = f


static func _load(file: String) -> Font:
	if not _cache.has(file):
		var src := load(DIR % file) as FontFile
		if src == null:
			return ThemeDB.fallback_font
		var f := src.duplicate() as FontFile
		f.multichannel_signed_distance_field = true
		f.set_extra_spacing(0, TextServer.SPACING_SPACE, 2)  # the condensed letters sit very close together
		f.set_extra_spacing(0, TextServer.SPACING_GLYPH, 0)
		f.fallbacks = [_symbols]  # stars, ticks and arrows
		_cache[file] = f
	return _cache[file]
