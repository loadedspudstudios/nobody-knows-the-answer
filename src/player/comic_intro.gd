class_name ComicIntro
## P31-07: how you arrive in the comic reveal. Three entrances, three backdrops, three sounds and three things the red
## banner can say (Rule of Three). It is part of your profile, like your clothes, and the host cleans whatever comes in.
## Saved as indexes, so only ever add to the end of a list.

const PARTS: Dictionary = {
	"in": [["Hat tip", "Strolls in. Classy."], ["The trip", "Falls over. Gets up. Says nothing."], ["Heroic wind", "Indoors, and still windy."]],
	"back": [["Starburst", ""], ["Speed lines", ""], ["Pop dots", ""]],
	"sound": [["Dramatic sting", "Somebody hired an orchestra."], ["Air horn", "Sorry about this one."], ["Kazoo", "The budget ran out."]],
	"line": [["My title", "The one you wear, or a joke if you have none."], ["A joke about my job", "A new one each case."], ["My own words", ""]],
}
const NAMES: Dictionary = {"in": "Entrance", "back": "Backdrop", "sound": "Sound", "line": "Banner"}
const CLIPS: Array[String] = ["Intro_Tip", "Intro_Trip", "Intro_Wind"]
const BACKS: Array[Shader] = [preload("res://assets/ui/starburst.gdshader"), preload("res://assets/ui/speedlines.gdshader"), preload("res://assets/ui/popdots.gdshader")]
const SOUNDS: Array[String] = ["stinger", "airhorn", "kazoo"]
const OWN: int = 2  # "line": the player's own words
const TRIP: int = 1
const WIND: int = 2
const MAX_CHARS: int = 40
const DEFAULT: Dictionary = {"in": 0, "back": 0, "sound": 0, "line": 0, "text": ""}


## An intro the game can play, whatever came in: known parts, indexes in range, one short line of plain text.
static func clean(v: Variant) -> Dictionary:
	var out := DEFAULT.duplicate()
	if not v is Dictionary:
		return out
	var d: Dictionary = v
	for k: String in PARTS:
		var i: Variant = d.get(k, 0)
		out[k] = clampi(int(i), 0, 2) if i is int or i is float else 0
	if d.get("text") is String:
		out["text"] = Comms.clean(d["text"]).left(MAX_CHARS).strip_edges()
	return out


## Host: the banner. "tagline" is always safe to show; "own" is there only when the player wrote something.
static func banner(intro: Dictionary, title: String, joke: String) -> Dictionary:
	var it := clean(intro)
	var safe := Titles.title_name(title) if title != "" and int(it["line"]) != 1 else joke
	return {"tagline": safe, "own": it["text"] if int(it["line"]) == OWN else ""}


## What this player's banner says on this machine. `hush` = custom text is switched off here, or this player is muted.
static func words(panel: Dictionary, hush: bool) -> String:
	var own := str(panel.get("own", ""))
	return own if own != "" and not hush else str(panel["tagline"])


## The moving picture behind an agent, in one colour.
static func paint(rect: ColorRect, back: int, color: Color, centre: Vector2, aspect: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = BACKS[clampi(back, 0, 2)]
	mat.set_shader_parameter("ray_a", color.lightened(0.18))
	mat.set_shader_parameter("ray_b", color)
	mat.set_shader_parameter("core", color.lightened(0.7))
	mat.set_shader_parameter("centre", centre)
	mat.set_shader_parameter("aspect", aspect)
	rect.material = mat


## Plays the entrance, then settles into the pose.
static func enter(visual: Node3D, which: int, pose: int) -> void:
	var ap := CharacterLook.animator(visual)
	var clip := CLIPS[clampi(which, 0, 2)]
	if ap == null or not ap.has_animation(clip):
		UiKit.pose(visual, pose)
		return
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for c: Dictionary in ap.animation_finished.get_connections():
		ap.animation_finished.disconnect(c["callable"])
	ap.stop()
	ap.play(clip)
	ap.advance(0.0)
	ap.animation_finished.connect(func(_n: StringName) -> void: UiKit.pose(visual, pose), CONNECT_ONE_SHOT)


static func sound(tree: SceneTree, which: int, number: int) -> void:
	Sfx.play_ui(tree, SOUNDS[clampi(which, 0, 2)], -3.0 if which == 0 else -8.0, 1.0 + 0.06 * (number - 1))


## Flying paper and streaks of wind, over whoever is standing heroically in it.
class Wind:
	extends Control
	var t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		for i: int in 9:
			var y := size.y * fposmod(i * 0.387 + 0.05, 1.0)
			var long := size.x * (0.16 + 0.05 * (i % 3))
			var x := fposmod(t * (0.9 + 0.13 * (i % 4)) + i * 0.29, 1.4) * size.x * 1.2 - long
			draw_line(Vector2(x, y), Vector2(x + long, y), Color(1, 1, 1, 0.75), 3.0 + i % 3, true)
		for i: int in 6:
			var p := Vector2(fposmod(t * (0.55 + 0.1 * (i % 3)) + i * 0.23, 1.3) * size.x * 1.1 - 40, size.y * (0.12 + 0.15 * i) + sin(t * 5.0 + i * 2.0) * 26)
			draw_set_transform(p, t * (2.0 + i % 3) + i, Vector2(1, 0.55 + 0.45 * absf(sin(t * 4.0 + i))))
			draw_rect(Rect2(-17, -22, 34, 44), Color(1, 0.99, 0.95))
			draw_rect(Rect2(-17, -22, 34, 44), Look.INK, false, 3.0)
			for l: int in 3:
				draw_line(Vector2(-10, -10 + l * 9), Vector2(10, -10 + l * 9), Color(Look.INK, 0.5), 2.0)
		draw_set_transform(Vector2.ZERO)
