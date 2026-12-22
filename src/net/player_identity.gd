class_name PlayerIdentity
## P16-01: a persistent random player id, so a returning player is recognised over plain IP (mapped to the Steam id
## later). The ids live in user://profile.json. They are secrets: an id is what gets you your role and evidence back,
## so it goes to the host at the door and is never sent on to other players.
##
## Several game windows on one PC share user://, so the profile holds SLOTS ids and each running window takes the
## first free one. "Free" is decided by listening on a loopback port, which the OS releases even after a crash, so a
## relaunched window gets the same id back. `--pid=xyz` overrides everything (used by the network soak test).

const SLOTS: int = 8
const FIRST_LOCK_PORT: int = 24690

static var _lock: TCPServer = null
static var _slot: int = -1


static func ensure_ids(profile: Dictionary) -> bool:
	## Fills profile["player_ids"]; returns true if the profile changed and should be saved.
	var ids: Array = profile.get("player_ids", []) if profile.get("player_ids", []) is Array else []
	var fresh := false
	while ids.size() < SLOTS:
		ids.append(Crypto.new().generate_random_bytes(16).hex_encode())
		fresh = true
	profile["player_ids"] = ids
	return fresh


static func mine(profile: Dictionary) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--pid="):
			return a.trim_prefix("--pid=")
	ensure_ids(profile)
	return str((profile["player_ids"] as Array)[_claim_slot()])


static func _claim_slot() -> int:
	if _slot >= 0:
		return _slot
	for i: int in SLOTS:
		var s := TCPServer.new()
		if s.listen(FIRST_LOCK_PORT + i, "127.0.0.1") == OK:
			_lock = s
			_slot = i
			return i
	_slot = 0
	return 0


static func save_profile(profile: Dictionary) -> void:
	## P21-03: two windows on one PC share this file, so a title the other one earned meanwhile is kept.
	var disk: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://profile.json")) if FileAccess.file_exists("user://profile.json") else null
	if disk is Dictionary:
		profile["titles"] = Titles.clean((profile.get("titles", []) as Array) + Titles.clean((disk as Dictionary).get("titles", [])))
		profile["rep"] = maxi(int(profile.get("rep", 0)), int(str((disk as Dictionary).get("rep", 0))))
	write_json("user://profile.json", profile)


static func write_json(path: String, data: Dictionary) -> void:
	## Written aside and swapped in: two windows on one PC share these files, and a half-written one would lose the ids.
	var tmp := "%s.%d.tmp" % [path, OS.get_process_id()]
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


static func tag(pid: String) -> String:
	## P17-03: what other players may know someone by (volume and mute are remembered under it). One way: the id
	## itself, which is what gets you your desk back, can't be worked out from it.
	return ("nkta:" + pid).sha256_text().left(16)
