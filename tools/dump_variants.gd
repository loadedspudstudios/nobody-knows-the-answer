extends SceneTree
## P20-03: writes variants of every case to a JSON file, for tools/check_variants.py.
## godot --headless --script res://tools/dump_variants.gd -- OUT.json SEED,SEED,...


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := {}
	for c: Dictionary in CaseLibrary.load_all():
		for s: String in args[1].split(","):
			var v := CaseVariation.apply(c, int(s))
			out["%s:%s" % [c["id"], s]] = v
			for team: int in [2, 3, 4]:  # P33-18
				out["%s:%s:%d" % [c["id"], s, team]] = CaseDealer.deal(v, team)
			if v.has("ending"):  # P34-06
				out["%s:%s:again" % [c["id"], s]] = CaseDealer.deal(v, 4, ["D1", "D8", "J8", "D7"])
	FileAccess.open(args[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
