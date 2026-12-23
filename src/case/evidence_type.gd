class_name EvidenceType
## P24: what kind of thing a piece of evidence is, and the label that travels with it. One place decides, so the printed
## page, the thing on the corkboard and the packing screen always agree. Everything here is public once it is packed:
## a label says what it is, who sent it, how it was filed and what has been done to it, never what it means.

const PHOTO: String = "photo"
const STILL: String = "still"  # a frame off a security tape
const SAMPLE: String = "sample"  # a real thing, in a clear bag
const PRINT: String = "print"
const LAB: String = "lab"
const STATEMENT: String = "statement"
const TRANSCRIPT: String = "transcript"
const BANK: String = "bank"
const PHONE: String = "phone"
const LOG: String = "log"
const MESSAGE: String = "message"
const MAP: String = "map"
const TIMELINE: String = "timeline"
const PROFILE: String = "profile"
const THEORY: String = "theory"
const RECORD: String = "record"
const IDENT: String = "ident"  # P26-06: who or what fits a description
const CLASH: String = "clash"  # P26-08: the Lead's cards
const CHANCE: String = "chance"

const NAMES: Dictionary = {
	PHOTO: "PHOTO", STILL: "CCTV STILL", SAMPLE: "PHYSICAL ITEM", PRINT: "FINGERPRINT", LAB: "LAB REPORT", STATEMENT: "STATEMENT",
	TRANSCRIPT: "TRANSCRIPT", BANK: "FINANCIAL RECORD", PHONE: "PHONE RECORD", LOG: "ACCESS LOG", MESSAGE: "MESSAGE", MAP: "MAP",
	TIMELINE: "TIMELINE", PROFILE: "SUSPECT", THEORY: "THEORY", RECORD: "RECORD",
	IDENT: "ID REPORT", CLASH: "CONTRADICTION", CHANCE: "OPPORTUNITY",
}
## Pieces that look different on the board from what the case file's `pin.piece` says.
const PIECE: Dictionary = {STILL: "still", LAB: "lab", BANK: "bank", PHONE: "phone", TIMELINE: "strip", IDENT: "ident", CLASH: "clash", CHANCE: "chance"}

## What has been done to it so far (P24-01). Frozen when it is packed.
const INCONCLUSIVE: String = "INCONCLUSIVE"
const NOT_COMPARED: String = "NOT COMPARED"
const NO_MATCH: String = "NO MATCH YET"
const LAB_TESTED: String = "LAB TESTED"
const CROSS_CHECKED: String = "CROSS-CHECKED"
const ON_RECORD: String = "ON RECORD"
const NOT_CHECKED: String = "NOT CHECKED"
const ON_FILE: String = "ON FILE"
const ALL_FIT: String = "3 OF 3 FIT"
## P26-04: somebody has been asked whether it's true.
const CHECKING: String = "BEING CHECKED"
const CHECKED: String = "CHECKED"
const NO_CHECK: String = "COULDN'T CHECK"

## The department colours, as on the desks.
const DEPT_COLOR: Dictionary = {Roles.LEAD: "mustard", Roles.FORENSIC: "mint", Roles.INTEL: "blue", Roles.FIELD: "coral"}


## `e` is an item from the case file.
static func of(e: Dictionary) -> String:
	var pin: Dictionary = e.get("pin", {})
	var kind := str(e.get("kind", ""))
	var tool := str(e.get("tool", ""))
	if e.has("type"):  # P25-07: a records search says what it printed
		return str(e["type"])
	if tool == "lab_request" and str(pin.get("piece", "")) != PRINT:
		return LAB
	if tool == "print_compare" or str(pin.get("piece", "")) == PRINT:
		return PRINT
	if str(pin.get("piece", "")) == "bag":
		return SAMPLE
	if kind == "match":
		return TIMELINE
	match tool:
		"money_records":
			return BANK
		"comms_logs":
			return PHONE if kind == "log" else MESSAGE
		"access_logs":
			return STILL if kind == "record" or kind == "photo" else LOG
		"scene_photos":
			return PHOTO
		"location_map":
			return MAP
	return STATEMENT if kind == "statement" else RECORD


## The type of anything that can lie on the floor or hang on the board, packed or not.
static func of_sheet(d: Dictionary) -> String:
	if d.has("type"):
		return str(d["type"])
	return str({"mugshot": PROFILE, "theory": THEORY}.get(str(d.get("kind", "")), ""))


## What the label says has been done to it. `compared`: {suspect index: did it match}, `matched`: that suspect's name.
## `sure`: how sure a witness was when they signed (P26-02), `check`: what came of checking it (P26-04).
static func state_of(e: Dictionary, compared: Dictionary, matched: String, sure: String = "", check: String = "") -> String:
	if e.get("inconclusive", false):
		return INCONCLUSIVE
	match of(e):
		PRINT:
			return "MATCH: %s%s" % [matched.to_upper(), " · %d%%" % int(e["confidence"]) if e.has("confidence") else ""] if matched != "" else (NOT_COMPARED if compared.is_empty() else NO_MATCH)
		LAB:
			return LAB_TESTED
		TIMELINE:
			return CROSS_CHECKED
		STATEMENT:
			if check == "":
				check = ON_RECORD if e.get("hidden", false) and sure == "" else NOT_CHECKED
			return "%s · %s" % [sure, check] if sure != "" else check
		IDENT:
			return ALL_FIT
	return CROSS_CHECKED if e.get("chain", false) else ON_FILE


static func number(d: Dictionary) -> String:
	return "#%d" % int(d["no"]) if int(d.get("no", 0)) > 0 else ""


static func color(role: String) -> Color:
	return Palette.COLORS[DEPT_COLOR.get(role, "khaki")] as Color


## "FORENSICS", or "FORENSICS + INTEL" for something two departments got together (P24-06).
static func origin(d: Dictionary) -> String:
	var from: Array = (d.get("label", {}) as Dictionary).get("from", [])
	return " + ".join(from.map(func(r: String) -> String: return SHORT.get(r, r)))


const SHORT: Dictionary = {Roles.LEAD: "LEAD", Roles.FORENSIC: "FORENSICS", Roles.INTEL: "INTEL", Roles.FIELD: "FIELD"}


## One line for a mouse-over: "#14  CCTV STILL  INTEL  ON FILE".
## P27-02: `now` is what the team has made of it since, and takes the place of what the label said when it was packed.
static func line(d: Dictionary, now: String = "") -> String:
	var l: Dictionary = d.get("label", {})
	if l.is_empty():
		return ""
	return " · ".join([number(d), NAMES.get(of_sheet(d), ""), origin(d), now if now != "" else str(l.get("state", ""))])
