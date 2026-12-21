class_name ResumeStore
## P16-04: the host's in-progress case snapshot, user://resume.json. Written every 30 s during a case (and when the
## host quits on purpose), read once when the host opens an office again, deleted when the case ends.
## It holds progress and ids, not case text answers: the case file is read from data/cases again. It never leaves the
## host's machine. JSON.from_native keeps Vector2s, ints and int keys intact.

const VERSION: int = 1

static var path: String = "user://resume.json"  # the autotests swap in their own file


static func save(snapshot: Dictionary) -> bool:
	snapshot["version"] = VERSION
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(JSON.from_native(snapshot)))
	f.close()  # a crash mid-write must not eat the last good snapshot, so write aside and swap
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


static func load_snapshot(cases: Dictionary) -> Dictionary:
	## {} when there is nothing usable (no file, damaged, an older format, or the case file has changed since).
	if not FileAccess.file_exists(path):
		return {}
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var native: Variant = JSON.to_native(raw) if raw != null else null
	if not (native is Dictionary):
		return {}
	var s: Dictionary = native
	var id := str(s.get("case_id", ""))
	if int(s.get("version", 0)) != VERSION or not cases.has(id) or int(s.get("case_hash", 0)) != case_hash(cases[id]):
		return {}
	return s


static func case_hash(c: Dictionary) -> int:
	return JSON.stringify(c).hash()


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
