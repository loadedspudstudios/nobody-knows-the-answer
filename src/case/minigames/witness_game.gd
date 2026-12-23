class_name WitnessGame
extends MiniGame
## D1, Phone a witness: they ramble, and you hear how they sound. The manual says how to talk to this kind of person and
## what to ask them next. The answer is a tone and a question for every line they say.

const HELLOS: Array[String] = ["HELLO-O-O?", "WHAT.", "...YES?"]  # how they pick up
const TONES: Array[String] = ["FRIENDLY", "CALM", "FIRM"]  # the same three as Casework's replies
const ASKS: Array[String] = ["WHAT", "WHERE", "WHEN"]
const SOUNDS: Array[String] = ["SNIFFING", "SHOUTING", "WHISPERING"]
const TOPICS: Array[String] = ["CAT", "SOUP", "KNEE", "COUSIN", "BUS"]
const TALK: Array[Array] = [
	["My cat saw it too. She won't talk.", "Hold on, the cat is on the stove.", "My cat never trusted that man."],
	["I had just put the soup on.", "You can't rush a soup.", "My soup is getting cold."],
	["My knee knew something was wrong.", "I can't run with this knee.", "The doctor says my knee is fine. It's not."],
	["My cousin said I should call.", "You sound just like my cousin.", "My cousin once met a policeman."],
	["The bus was late again.", "I only take the bus for the heating.", "The bus driver waves at me."],
]
const LINES: Array[int] = [1, 3, 3]


func title() -> String:
	return "Phone a witness"


func praise() -> String:
	return "THEY'RE TALKING!"


func blunder() -> String:
	return "got hung up on"


## What they say, as the caller hears it.
static func words(r: Dictionary) -> String:
	var out: PackedStringArray = []
	for i: int in (r["topics"] as Array).size():
		out.append(TALK[r["topics"][i]][r["said"][i]])
	return " ".join(out).trim_suffix(".") + (", dear." if r["dear"] else ".")


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for hello: String in mixed(rng, HELLOS).slice(0, level + 1):
		var steps: Array = []
		if level == BRUTAL:
			var last := rng.randi_range(0, 1)
			steps.append({"head": "Do they mention two things?", "do": "which", "map": last, "rows": [row("Only the %s one counts." % ["FIRST", "LAST"][last])]})
		var asks := mixed(rng, [0, 1, 2, rng.randi_range(0, 2), rng.randi_range(0, 2)])
		var rows: Array = []
		for q: int in 3:
			var on: Array = range(TOPICS.size()).filter(func(i: int) -> bool: return asks[i] == q).map(func(i: int) -> String: return TOPICS[i])
			rows.append(row("%s: ask %s." % [", ".join(on), ASKS[q]]))
		steps.append({"head": "What do they go on about?", "do": "topic", "map": asks, "rows": rows})
		if level == BRUTAL:
			steps.append({"head": "Asked that the last time?", "do": "twice", "map": 0, "rows": [row("Take the next: WHAT, WHERE, WHEN, WHAT.")]})
		var tones := mixed(rng, [0, 1, 2])
		steps.append({"head": "How do they sound?", "do": "sound", "map": tones, "rows": range(3).map(func(i: int) -> Dictionary: return row("%s: be %s." % [SOUNDS[i], TONES[tones[i]]]))})
		if level >= TRICKY:
			var t := rng.randi_range(0, 2)
			steps.append({"head": "Did they call you \"dear\"?", "do": "dear", "map": t, "rows": [row("Then be %s this time, whatever they sound like." % TONES[t])]})
		out.append({"tab": hello if level > EASY else "", "which": [hello], "steps": steps, "title": title(), "foot": "One tone and one question for everything they say."})
	return out


static func number_of(picks: Array) -> int:
	var n := 0
	for i: int in range(picks.size() - 1, -1, -1):
		n = n * 9 + int(picks[i][0]) * 3 + int(picks[i][1])
	return n


## The tone it ended on: that is how they talk to you from then on.
static func last_tone(answer: int, lines: int) -> int:
	return (answer / int(pow(9, lines - 1))) / 3


func count(seen: Dictionary) -> int:
	return int(pow(9, (seen["lines"] as Array).size()))


func left(all_pages: Array, seen: Dictionary, _facts: Dictionary) -> Array:
	var picks: Array = []
	for r: Dictionary in seen["lines"]:
		var topic: int = r["topics"][0]
		var tone := 0
		var ask := 0
		for s: Dictionary in page_for(all_pages, seen)["steps"]:
			match str(s["do"]):
				"which":
					topic = r["topics"][-1 if s["map"] == 1 else 0]
				"topic":
					ask = s["map"][topic]
				"twice":
					if not picks.is_empty() and picks.back()[1] == ask:
						ask = (ask + 1) % 3
				"sound":
					tone = s["map"][r["sound"]]
				"dear":
					tone = s["map"] if r["dear"] else tone
		picks.append([tone, ask])
	return [number_of(picks)]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var mood := rng.randi_range(0, 2)
	var topics := mixed(rng, range(TOPICS.size()))
	var lines: Array = []
	var dear := rng.randi_range(0, 2)  # at least one of the three
	for i: int in LINES[level]:
		var about: Array = [topics[i]]
		if level == BRUTAL and (i != 1 or rng.randi_range(0, 1) == 0):
			about.append(topics[(i + 1 + rng.randi_range(0, 1)) % 5])
		lines.append({"topics": about, "said": about.map(func(_t: int) -> int: return rng.randi_range(0, 2)),
			"sound": rng.randi_range(0, 2) if level == BRUTAL else mood, "dear": level >= TRICKY and (i == dear or rng.randi_range(0, 3) == 0)})
	var seen := {"page": p["which"][0], "lines": lines}
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
