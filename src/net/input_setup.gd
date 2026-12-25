extends Node
## Registers the game's input actions at startup so project.godot stays readable.

const KEYS: Dictionary = {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT],
	"interact": [KEY_E],
	"drop": [KEY_Q],
	"ping": [KEY_TAB],
	"pause_menu": [KEY_ESCAPE],
	"vote_yes": [KEY_Y],
	"vote_no": [KEY_N],
	"notebook": [KEY_N],  # P15-06 (only during a case, when vote_no means nothing)
	"manual": [KEY_T],  # P33-03: the Lead's manual, anywhere, during a case
	"case_file": [KEY_G],  # P29-02: flip the briefing pages; open the case file during a case
	"swap_role": [KEY_F],  # also: office ghosts flicker a lamp
	"special": [KEY_R],  # spin your chair while seated; office ghosts rattle furniture
	"skip": [KEY_SPACE],
	"push_to_talk": [KEY_V],
	"voice_mute": [KEY_M],
	"quick_call": [KEY_C],  # P17-05: hold for the wheel
	"emote": [KEY_B],  # P28-03: hold for the emote wheel, tap at a teammate for a high five
	"chat": [KEY_ENTER, KEY_KP_ENTER],  # P17-06
	"pause_clock": [KEY_P],  # P16-03: host only, while someone is reconnecting
}
const MOUSE: Dictionary = {
	"throw": MOUSE_BUTTON_LEFT,
	"inspect": MOUSE_BUTTON_RIGHT,
}


func _ready() -> void:
	for action: String in KEYS:
		_ensure(action)
		for key: int in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key as Key
			InputMap.action_add_event(action, ev)
	for action: String in MOUSE:
		_ensure(action)
		var mev := InputEventMouseButton.new()
		mev.button_index = MOUSE[action] as MouseButton
		InputMap.action_add_event(action, mev)


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
