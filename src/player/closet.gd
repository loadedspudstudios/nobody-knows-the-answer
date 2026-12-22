class_name Closet
## P21-04/P21-05: everything the wardrobe holds. The first three of a category are always there; the rest are unlocked by
## the agency's reputation ("rep") or by a title you have earned ("title", see Titles). Clothes never change how a case
## plays, so this list may go past three (open question Q20, answer A).
## An item is [label, mesh in CHAR_Base.glb ("" = nothing), unlock rule]. Only ever add to the end of a list: saved
## profiles and case records store the index.

const ITEMS: Dictionary = {
	"hat": [["Fedora", "COS_Hat_Fedora", {}], ["Baseball cap", "COS_Hat_Cap", {}], ["No hat", "", {}],
		["Cowboy hat", "COS_Hat_Cowboy", {"rep": 10}], ["Bobble hat", "COS_Hat_Beanie", {"title": "string_theorist"}], ["Propeller cap", "COS_Hat_Propeller", {"title": "present"}]],
	"outfit": [["Plain shirt", "COS_Outfit_Shirt", {}], ["Hawaiian shirt", "COS_Outfit_Hawaiian", {}], ["Trench coat", "COS_Outfit_Trench", {}],
		["Sweater vest", "COS_Outfit_Vest", {"title": "filing_cabinet"}], ["Coffee-stained shirt", "COS_Outfit_Stained", {"title": "coffee_addict"}], ["Tuxedo", "COS_Outfit_Tuxedo", {"rep": 60}]],
	"face": [["Oversized shades", "COS_Acc_Glasses", {}], ["Headset", "COS_Acc_Headset", {}], ["Nothing", "", {}],
		["Round glasses", "COS_Acc_Round", {"rep": 5}], ["Monocle", "COS_Acc_Monocle", {"title": "fingerprint"}], ["Perfect disguise", "COS_Acc_Disguise", {"title": "misidentification"}]],
	"neck": [["Terrible tie", "COS_Neck_Tie", {}], ["Office lanyard", "COS_Neck_Lanyard", {}], ["Nothing", "", {}],
		["Bow tie", "COS_Neck_Bow", {"rep": 15}], ["Fish tie", "COS_Neck_Fish", {"rep": 30}], ["Gold medal", "COS_Neck_Medal", {"title": "good_at_this"}]],
	"pants": [["Sensible slacks", "", {}], ["Jeans", "COS_Pants_Jeans", {}], ["Khakis", "COS_Pants_Khakis", {}],
		["Shorts and socks", "COS_Pants_Shorts", {"rep": 20}], ["Pyjama bottoms", "COS_Pants_Pyjamas", {"title": "timeline"}], ["Golf trousers", "COS_Pants_Golf", {"rep": 45}]],
	"shoes": [["Black shoes", "", {}], ["Sneakers", "COS_Shoes_Sneakers", {}], ["Loafers", "COS_Shoes_Loafers", {}],
		["Cowboy boots", "COS_Shoes_Cowboy", {"rep": 12}], ["Bunny slippers", "COS_Shoes_Bunny", {"rep": 25}], ["Rubber boots", "COS_Shoes_Wellies", {"title": "enthusiast"}]],
	"skin": [["Light", "", {}], ["Medium", "", {}], ["Dark", "", {}]],
	"hair": [["Black", "", {}], ["Brown", "", {}], ["Ginger", "", {}]],
}
const NAMES: Dictionary = {"hat": "Hat", "outfit": "Top", "face": "Face", "neck": "Neck", "pants": "Trousers", "shoes": "Shoes", "skin": "Skin", "hair": "Hair"}
const DEFAULT: Dictionary = {"hat": 0, "outfit": 0, "face": 0, "neck": 0, "pants": 0, "shoes": 0, "skin": 1, "hair": 1}


static func rule(cat: String, i: int) -> Dictionary:
	return ITEMS[cat][i][2]


static func unlocked(cat: String, i: int, rep: int, titles: Array) -> bool:
	var r := rule(cat, i)
	return (not r.has("rep") or rep >= int(r["rep"])) and (not r.has("title") or r["title"] in titles)


## What a locked card says.
static func rule_text(cat: String, i: int) -> String:
	var r := rule(cat, i)
	if r.has("rep"):
		return "%d reputation" % int(r["rep"])
	return str(Titles.ALL[r["title"]]["name"]) if r.has("title") else ""


## A look the game can draw, whatever came in: known categories only, indexes in range. A look saved before P21 had one
## "accessory" for face and neck.
static func clean(c: Variant) -> Dictionary:
	var out := DEFAULT.duplicate()
	if not c is Dictionary:
		return out
	var d: Dictionary = c
	if d.has("accessory") and not d.has("face"):
		var old := _index(d["accessory"], 0, 2)
		d = d.merged({"face": [0, 2, 1][old], "neck": [0, 1, 0][old]})
	for k: String in out:
		out[k] = _index(d.get(k, out[k]), int(out[k]), (ITEMS[k] as Array).size() - 1)
	return out


static func _index(v: Variant, fallback: int, most: int) -> int:
	return clampi(int(v), 0, most) if v is int or v is float else fallback


## The same look with anything this player may not wear yet swapped for the plain choice.
static func allowed(c: Dictionary, rep: int, titles: Array) -> Dictionary:
	var out := clean(c)
	for k: String in out:
		if not unlocked(k, int(out[k]), rep, titles):
			out[k] = DEFAULT[k]
	return out


## Everything that opened up between two moments: ["Cowboy hat", ...].
static func news(rep0: int, titles0: Array, rep1: int, titles1: Array) -> Array[String]:
	var out: Array[String] = []
	for k: String in ITEMS:
		for i: int in (ITEMS[k] as Array).size():
			if unlocked(k, i, rep1, titles1) and not unlocked(k, i, rep0, titles0):
				out.append(str(ITEMS[k][i][0]))
	return out
