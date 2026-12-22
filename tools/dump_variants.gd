extends SceneTree
## P20-03: writes variants of every case to a JSON file, for tools/check_variants.py.
## godot --headless --script res://tools/dump_variants.gd -- OUT.json SEED,SEED,...


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := {}
	for c: Dictionary in CaseLibrary.load_all():
		for s: String in args[1].split(","):
			out["%s:%s" % [c["id"], s]] = CaseVariation.apply(c, int(s))
	FileAccess.open(args[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
