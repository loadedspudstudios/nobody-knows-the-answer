class_name MessageGame
extends MiniGame
## I6, Crack the message: a note glued together from symbols on coloured paper. The manual has the key: which symbol on
## which paper is which letter. The answer is the words of the note, picked in order from a tray of words.

const CUT_FROM: Array[String] = ["NEWSPAPER", "COMIC BOOK", "SOUP LABELS"]
const PAPERS: Array[String] = ["RED", "BLUE", "WHITE"]
## Every note is made from these, one per place, so the tray always holds words that would fit as well.
const WORDS: Array[Array] = [["HIDE", "FIND", "SEND", "SELL", "TAKE", "BURY"], ["CAKE", "DUCK", "SOUP", "GOLD", "FISH", "HATS"],
	["NEAR", "INTO", "OVER", "PAST", "FROM"], ["BOAT", "SHED", "TENT", "BARN", "POOL", "ROOF"], ["SOON", "LATE", "NOON", "FAST", "ONCE"]]
const PLACES: Array[Array] = [[1], [0, 1, 4], [0, 1, 2, 3, 4]]
const TRAY: Array[int] = [6, 9, 12]
const ABC: String = "ABCDEFGHIJKLMNOPRSTUVWYZ"  # 8 symbols on 3 papers


func title() -> String:
	return "Crack the message"


func praise() -> String:
	return "CRACKED IT!"


func blunder() -> String:
	return "read the note wrong"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for cut: String in mixed(rng, CUT_FROM).slice(0, level + 1):
		var key := mixed(rng, Array(ABC.split("")))
		var steps: Array = []
		if level >= TRICKY:
			var back := rng.randi_range(0, 1) == 1
			steps.append({"head": "Is the case number odd or even?", "do": "back", "map": {"odd": back, "even": not back}, "rows": [
				row("%s: every word is written backwards." % ("Odd" if back else "Even"))]})
		if level == BRUTAL:
			steps.append({"head": "Did it rain that night?", "do": "swap", "map": "rain", "rows": [row("Then the colours ran. RED is BLUE, BLUE is RED.")]})
		steps.append({"head": "What is it, and on which paper?", "do": "key", "map": key, "rows": range(8).map(func(i: int) -> Dictionary:
			return row("RED: %s     BLUE: %s     WHITE: %s" % [key[i * 3], key[i * 3 + 1], key[i * 3 + 2]], ["symbols", MixGame.SYMBOLS[i]]))})
		out.append({"tab": cut if level > EASY else "", "which": [cut], "steps": steps, "title": title(), "foot": "The words are on their tray. Four letters each."})
	return out


static func number_of(picks: Array, tray: int) -> int:
	var n := 0
	for i: int in picks:
		n = n * tray + i
	return n


func count(seen: Dictionary) -> int:
	return int(pow((seen["tray"] as Array).size(), (seen["note"] as Array).size()))


## One word of the note, read with the page.
static func read(p: Dictionary, word: Array, facts: Dictionary) -> String:
	var cuts := word.duplicate(true)
	var out := ""
	for s: Dictionary in p["steps"]:
		match str(s["do"]):
			"back":
				if s["map"][facts["number"]]:
					cuts.reverse()
			"swap":
				if facts["weather"] == s["map"]:
					for c: Array in cuts:
						c[1] = [1, 0, 2][c[1]]
			"key":
				for c: Array in cuts:
					out += str(s["map"][int(c[0]) * 3 + int(c[1])])
	return out


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var p := page_for(all_pages, seen)
	var picks := (seen["note"] as Array).map(func(w: Array) -> int: return (seen["tray"] as Array).find(read(p, w, facts)))
	return [] if -1 in picks else [number_of(picks, (seen["tray"] as Array).size())]


## `note`: words of [symbol, paper]. `tray`: words to pick from.
func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var key: Array = (p["steps"] as Array).back()["map"]
	var words: Array = (PLACES[level] as Array).map(func(i: int) -> String: return pick(rng, WORDS[i]))
	var more: Array = []
	for i: int in PLACES[level]:
		more.append_array((WORDS[i] as Array).filter(func(w: String) -> bool: return not w in words))
	var seen := {"page": p["which"][0], "tray": mixed(rng, words + mixed(rng, more).slice(0, TRAY[level] - words.size()))}
	seen["note"] = words.map(func(w: String) -> Array:
		var cuts: Array = Array(w.split("")).map(func(l: String) -> Array: return [key.find(l) / 3, key.find(l) % 3])
		for s: Dictionary in p["steps"]:
			if s["do"] == "swap" and facts["weather"] == s["map"]:
				for c: Array in cuts:
					c[1] = [1, 0, 2][c[1]]
			if s["do"] == "back" and s["map"][facts["number"]]:
				cuts.reverse()
		return cuts)
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
