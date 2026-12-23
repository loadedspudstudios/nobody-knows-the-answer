class_name AgentFile
## P28-01: the parts of you that are neither clothes nor your comic intro: three emotes, your vote stickers and the things
## you keep on your desk. Part of your profile and of the hello at the door, like ComicIntro; the host cleans whatever
## comes in. Everything is saved as an index or a short text, so only ever add to the end of a list.

const SLOTS: int = 3  # Rule of Three: on the wheel, per sticker and on the desk
const MAX_CHARS: int = 24
const NOTHING: int = -1  # an empty spot on the desk
## The words that come with the job. An empty text turns back into these.
const WORDS: Dictionary = {
	"yes": ["LET'S GO", "FINE, I GUESS", "MY MOM SAID YES"],
	"no": ["ABSOLUTELY NOT", "NOT ON MY LUNCH", "ASK MY LAWYER"],
}
const DEFAULT: Dictionary = {
	"emotes": [0, 1, 2],
	"yes": ["LET'S GO", "FINE, I GUESS", "MY MOM SAID YES"], "yes_pick": 0,
	"no": ["ABSOLUTELY NOT", "NOT ON MY LUNCH", "ASK MY LAWYER"], "no_pick": 0,
	"desk": [0, 1, 2],
}


## A file the game can use, whatever came in.
static func clean(v: Variant) -> Dictionary:
	var d: Dictionary = v if v is Dictionary else {}
	var out := DEFAULT.duplicate(true)
	out["emotes"] = _picks(d.get("emotes"), DEFAULT["emotes"], 0, Emotes.LIST.size())
	out["desk"] = _picks(d.get("desk"), DEFAULT["desk"], NOTHING, DeskToy.LIST.size())
	for kind: String in WORDS:
		var texts: Variant = d.get(kind)
		for i: int in SLOTS:
			var t: Variant = (texts as Array)[i] if texts is Array and i < (texts as Array).size() else ""
			var ok := clean_text(t) if t is String else ""
			out[kind][i] = ok if ok != "" else WORDS[kind][i]
		var p: Variant = d.get(kind + "_pick", 0)
		out[kind + "_pick"] = clampi(int(p), 0, SLOTS - 1) if p is int or p is float else 0
	return out


## One short line: no control characters (Comms) and nothing that looks like markup.
static func clean_text(t: String) -> String:
	var plain := Comms.clean(t)
	for bad: String in ["[", "]", "<", ">"]:
		plain = plain.replace(bad, "")
	return plain.strip_edges().left(MAX_CHARS).strip_edges()


## Three different picks out of `count`. Anything odd or double becomes the first free default.
static func _picks(v: Variant, standard: Array, least: int, count: int) -> Array:
	var got: Array = v if v is Array else standard
	var out: Array = []
	for i: int in SLOTS:
		var n: Variant = got[i] if i < got.size() else standard[i]
		var pick := int(n) if (n is int or n is float) and int(n) >= least and int(n) < count else int(standard[i])
		if pick != NOTHING and pick in out:
			pick = range(count).filter(func(k: int) -> bool: return not k in out)[0] if least == 0 else NOTHING
		out.append(pick)
	return out


## Puts something in a slot. If it is already in another one, the two change places.
static func put(list: Array, slot: int, pick: int) -> Array:
	var out := list.duplicate()
	var other := out.find(pick) if pick != NOTHING else -1
	if other >= 0:
		out[other] = out[slot]
	out[slot] = pick
	return out


## The same file with everything the player typed taken out.
static func wordless(file: Dictionary) -> Dictionary:
	var out := clean(file)
	for kind: String in WORDS:
		out[kind] = (WORDS[kind] as Array).duplicate()
	return out


static func has_own_words(file: Dictionary) -> bool:
	return WORDS.keys().any(func(k: String) -> bool: return file.get(k, WORDS[k]) != WORDS[k])


static func of(peer: int) -> Dictionary:
	return clean(Net._info(peer).get("file", {}))


## P31-08, P28-11: a friend's own words are not shown here if you switched that off, or muted them.
static func hushed(peer: int) -> bool:
	if peer == Net.multiplayer.get_unique_id():
		return false
	return not Settings.on("custom_text") or Settings.person_muted(str(Net.players.get(peer, {}).get("tag", "")))


## What this player's sticker says on this machine.
static func sticker(peer: int, yes: bool) -> String:
	var kind := "yes" if yes else "no"
	var file := of(peer)
	return str((WORDS if hushed(peer) else file)[kind][int(file[kind + "_pick"])])
