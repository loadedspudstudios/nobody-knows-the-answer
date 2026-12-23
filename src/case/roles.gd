class_name Roles
## P2-08: the four slice roles, combined for smaller parties, and claim resolution.

const LEAD: String = "lead"
const FORENSIC: String = "forensic"
const INTEL: String = "intel"
const FIELD: String = "field"
const ALL: Array[String] = [LEAD, FORENSIC, INTEL, FIELD]
const NAMES: Dictionary = {
	LEAD: "Lead Investigator", FORENSIC: "Forensics Specialist", INTEL: "Intelligence Analyst", FIELD: "Field Investigator",
}
## Office node per role. P18-12: the Lead's is a station on the central island, not a desk.
const DESKS: Dictionary = {LEAD: "LeadDesk", FORENSIC: "ForensicBench", INTEL: "IntelDesk", FIELD: "FieldDesk"}
## Three taglines per role for the mugshot reveal (Rule of Three).
const TAGLINES: Dictionary = {
	LEAD: ["The Clipboard Commander", "Professional Hunch-Haver", "Signs Things Dramatically"],
	FORENSIC: ["The Printer Whisperer", "Licks Evidence (Allegedly)", "Owns Eleven Magnifying Glasses"],
	INTEL: ["Has Never Seen Daylight", "Reply-All Survivor", "Knows Your Wi-Fi Password"],
	FIELD: ["Has Met A Witness Once", "Takes Blurry Photos", "Lost Their Car Keys At A Crime Scene"],
}
const RANKS: Array[String] = ["Detective", "Inspector", "Agent"]
## P3-02: every station has exactly three tools (Rule of Three). [tool id, label].
const TOOLS: Dictionary = {
	LEAD: [["suspect_files", "Suspect Files"], ["theory", "Theory Cards"], ["accusation", "Accusation Form"]],
	FORENSIC: [["print_compare", "Print Compare"], ["evidence_exam", "Evidence Exam"], ["lab_request", "Lab Request"]],
	INTEL: [["comms_logs", "Comms"], ["money_records", "Records"], ["access_logs", "Surveillance"]],
	FIELD: [["witness_statements", "Witness Statements"], ["scene_photos", "Scene Photos"], ["location_map", "Location Map"]],
}
const STATIONS: Dictionary = {LEAD: "Case Island", FORENSIC: "Lab Bench", INTEL: "Intel Computer", FIELD: "Field Desk"}
const PAPER_PER_ROLE: int = 4  # P32-01: the last three drawers get less (CaseTiers)
const PAPER_SHORTAGE: int = 2  # P20-06
## P14-06: party-size tuning. A player holding two roles works two stations, so smaller parties get a little more
## time. Starting values; retune from the busy % in the playtest log (tools/busy_report.py).
const PARTY_TIMER: Dictionary = {1: 1.15, 2: 1.15, 3: 1.05, 4: 1.0}


static func timer_scale(player_count: int) -> float:
	return float(PARTY_TIMER.get(player_count, 1.0))


static func slots_for(player_count: int) -> Array:
	## Each slot is a group of roles one player holds. P33-01: the Lead only leads. They have the manual, so they must
	## not have the evidence as well. Forensics and Intelligence never hold both ends of a key link, so they go together.
	match player_count:
		1, 2:
			return [[LEAD], [FORENSIC, INTEL, FIELD]]
		3:
			return [[LEAD], [FORENSIC, INTEL], [FIELD]]
		_:
			return [[LEAD], [FORENSIC], [INTEL], [FIELD]]


static func slot_of(slots: Array, role: String) -> int:
	for i: int in slots.size():
		if role in slots[i]:
			return i
	return -1


static func assign(peers: Array, claims: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	## peers: [peer_id]; claims: {peer_id: role}. Returns {peer_id: [roles]}.
	## Claimed slots are honored; ties and unclaimed players are resolved randomly.
	var slots := slots_for(peers.size())
	var result := {}
	var free_slots: Array = range(slots.size())
	var order: Array = peers.duplicate()
	_shuffle(order, rng)
	# Pass 1: claims (random order breaks ties).
	for p: int in order:
		if not claims.has(p):
			continue
		var s := slot_of(slots, claims[p])
		if s in free_slots:
			result[p] = slots[s].duplicate()
			free_slots.erase(s)
	# Pass 2: everyone else gets a random free slot.
	_shuffle(free_slots, rng)
	for p: int in order:
		if result.has(p):
			continue
		if free_slots.is_empty():
			result[p] = []  # more players than slots (post-slice)
		else:
			result[p] = slots[free_slots.pop_back()].duplicate()
	return result


static func display(roles: Array) -> String:
	return " + ".join(roles.map(func(r: String) -> String: return NAMES[r]))


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
