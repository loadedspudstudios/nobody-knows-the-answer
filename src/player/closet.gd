class_name Closet
## P21-04/P21-05: everything the wardrobe holds. The first three of a category are always there; most of the rest are
## unlocked by the agency's reputation ("rep") or by a title you have earned ("title", see Titles). P31 added a second
## body, hairstyles, skin tones, the clothes that came with them and the ridiculous hats. Both bodies wear everything.
## Clothes never change how a case
## plays, so this list may go past three (open question Q20, answer A).
## An item is [label, mesh in CHAR_Base.glb ("" = nothing), unlock rule]. Only ever add to the end of a list: saved
## profiles and case records store the index.

const ITEMS: Dictionary = {
	"hat": [["Fedora", "COS_Hat_Fedora", {}], ["Baseball cap", "COS_Hat_Cap", {}], ["No hat", "", {}],
		["Cowboy hat", "COS_Hat_Cowboy", {"rep": 10}], ["Bobble hat", "COS_Hat_Beanie", {"title": "string_theorist"}], ["Propeller cap", "COS_Hat_Propeller", {"title": "present"}],
		["Big bow", "COS_Hat_Bow", {}], ["Sun hat", "COS_Hat_Sun", {}],
		["A cat", "COS_Hat_Cat", {}], ["Safety cone", "COS_Hat_Cone", {}], ["Jack-o'-lantern", "COS_Hat_Pumpkin", {}], ["Santa hat", "COS_Hat_Santa", {}], ["Disco ball", "COS_Hat_Disco", {}],
		["Rubber duck", "COS_Hat_Duck", {}], ["Toilet plunger", "COS_Hat_Plunger", {"rep": 8}], ["Potted cactus", "COS_Hat_Cactus", {"rep": 14}], ["Birthday cake", "COS_Hat_Cake", {"rep": 22}],
		["Police siren", "COS_Hat_Siren", {"rep": 28}], ["Shark", "COS_Hat_Shark", {"rep": 36}], ["Flying saucer", "COS_Hat_Saucer", {"rep": 50}]],
	"outfit": [["Plain shirt", "COS_Outfit_Shirt", {}], ["Hawaiian shirt", "COS_Outfit_Hawaiian", {}], ["Trench coat", "COS_Outfit_Trench", {}],
		["Sweater vest", "COS_Outfit_Vest", {"title": "filing_cabinet"}], ["Coffee-stained shirt", "COS_Outfit_Stained", {"title": "coffee_addict"}], ["Tuxedo", "COS_Outfit_Tuxedo", {"rep": 60}],
		["Ruffled blouse", "COS_Outfit_Blouse", {}], ["Power blazer", "COS_Outfit_Blazer", {}], ["Spotted dress", "COS_Outfit_Dress", {}], ["Evening gown", "COS_Outfit_Gown", {"rep": 40}]],
	"face": [["Oversized shades", "COS_Acc_Glasses", {}], ["Headset", "COS_Acc_Headset", {}], ["Nothing", "", {}],
		["Round glasses", "COS_Acc_Round", {"rep": 5}], ["Monocle", "COS_Acc_Monocle", {"title": "fingerprint"}], ["Perfect disguise", "COS_Acc_Disguise", {"title": "misidentification"}], ["Cat-eye glasses", "COS_Acc_CatEye", {}], ["Hoop earrings", "COS_Acc_Hoops", {}]],
	"neck": [["Terrible tie", "COS_Neck_Tie", {}], ["Office lanyard", "COS_Neck_Lanyard", {}], ["Nothing", "", {}],
		["Bow tie", "COS_Neck_Bow", {"rep": 15}], ["Fish tie", "COS_Neck_Fish", {"rep": 30}], ["Gold medal", "COS_Neck_Medal", {"title": "good_at_this"}], ["Pearls", "COS_Neck_Pearls", {}], ["Silk scarf", "COS_Neck_Scarf", {}]],
	"pants": [["Sensible slacks", "", {}], ["Jeans", "COS_Pants_Jeans", {}], ["Khakis", "COS_Pants_Khakis", {}],
		["Shorts and socks", "COS_Pants_Shorts", {"rep": 20}], ["Pyjama bottoms", "COS_Pants_Pyjamas", {"title": "timeline"}], ["Golf trousers", "COS_Pants_Golf", {"rep": 45}],
		["Pencil skirt", "COS_Pants_Pencil", {}], ["Pleated skirt", "COS_Pants_Pleated", {}], ["Leggings", "COS_Pants_Leggings", {}]],
	"shoes": [["Black shoes", "COS_Shoes_Black", {}], ["Sneakers", "COS_Shoes_Sneakers", {}], ["Loafers", "COS_Shoes_Loafers", {}],
		["Cowboy boots", "COS_Shoes_Cowboy", {"rep": 12}], ["Bunny slippers", "COS_Shoes_Bunny", {"rep": 25}], ["Rubber boots", "COS_Shoes_Wellies", {"title": "enthusiast"}],
		["High heels", "COS_Shoes_Heels", {}], ["Ballet flats", "COS_Shoes_Flats", {}], ["Knee boots", "COS_Shoes_KneeBoots", {}]],
	"body": [["Male", "", {}], ["Female", "", {}]],
	"skin": [["Light", "", {}], ["Medium", "", {}], ["Dark", "", {}], ["Porcelain", "", {}], ["Peach", "", {}], ["Olive", "", {}], ["Tan", "", {}], ["Brown", "", {}], ["Ebony", "", {}],
		["Alien green", "", {}], ["Grape", "", {}], ["Blueberry", "", {}], ["Bubblegum", "", {}], ["Fake tan", "", {}], ["Cartoon yellow", "", {}], ["Sunburn", "", {}], ["Seasick", "", {}], ["Statue", "", {}]],
	"style": [["Short crop", "COS_Hair_Short", {}], ["Bob", "COS_Hair_Bob", {}], ["Ponytail", "COS_Hair_Ponytail", {}], ["Long", "COS_Hair_Long", {}], ["Pencil bun", "COS_Hair_Bun", {}], ["Curls", "COS_Hair_Curly", {}], ["Bald", "COS_Hair_Bald", {}]],
	"hair": [["Black", "", {}], ["Brown", "", {}], ["Ginger", "", {}], ["Blonde", "", {}], ["Silver", "", {}], ["Pink", "", {}], ["Blue", "", {}], ["Green", "", {}]],
}
## The order the wardrobe shows them in, where it isn't the order above: skin from pale to dark, then the silly ones.
const ORDER: Dictionary = {"skin": [3, 0, 4, 1, 5, 6, 7, 2, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]}
## Pieces that swallow others whole: a dress has no trousers under it, and a pumpkin has a face of its own.
const HIDES: Dictionary = {"COS_Outfit_Dress": ["pants"], "COS_Outfit_Gown": ["pants"], "COS_Hat_Pumpkin": ["face", "style"]}
const NAMES: Dictionary = {"hat": "Hat", "outfit": "Top", "face": "Face", "neck": "Neck", "pants": "Bottoms", "shoes": "Shoes",
	"body": "Body", "skin": "Skin", "style": "Hairstyle", "hair": "Hair colour"}
const DEFAULT: Dictionary = {"hat": 0, "outfit": 0, "face": 0, "neck": 0, "pants": 0, "shoes": 0, "body": 0, "skin": 1, "style": 0, "hair": 1}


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


## The meshes a (clean) look puts on.
static func worn(look: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var hidden: Array = []
	for cat: String in ITEMS:
		hidden.append_array(HIDES.get(_mesh(look, cat), []))
	for cat: String in ITEMS:
		if _mesh(look, cat) != "" and not cat in hidden:
			out.append(_mesh(look, cat))
	return out


static func _mesh(look: Dictionary, cat: String) -> String:
	return str(ITEMS[cat][int(look[cat])][1])


## Picking the other body for the first time also swaps the haircut nobody has chosen yet.
static func with_body(look: Dictionary, body: int) -> Dictionary:
	var out := clean(look)
	if int(out["style"]) == int(out["body"]):  # Short crop on the first body, Bob on the second
		out["style"] = body
	out["body"] = body
	return clean(out)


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
