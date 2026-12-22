class_name Barks
## P19-06: every line the Supervisor and the office characters say, in named sets, and the placeholder voice.
##
## Until Phase 22 the voices are "text to bark": a mumble per word, at each character's own pitch. A recorded line
## replaces the mumble by itself: save it as assets/audio/voice/<who>_<set>_<number>.ogg (or .wav), numbered from 0 in
## the order below, for example janitor_chat_2.ogg. {name}, {role} and {dig} are filled in by the host.
##
## House rule: nothing here may say anything about a case. The only case words a character ever speaks are the title of
## a minigame the listener already has on their own screen ({dig}), and only to that listener.

const DIR: String = "res://assets/audio/voice/"
const PITCH: Dictionary = {"supervisor": 0.62, "janitor": 0.78, "receptionist": 1.35, "it": 1.0, "intern": 1.6}

const LINES: Dictionary = {
	"supervisor": {
		"jam": ["{name}, the printer is jammed. You broke it. You fix it.", "{name}. The printer. AGAIN.", "Printer jam! {name}, that's on you."],
		"jam_micromanager": ["{name}, the printer has been jammed for four seconds. Five. Six. I'm counting.", "{name}, unjam the printer, then tell me how many pages it was."],
		"jam_slacker": ["{name}, the printer's making a noise. Or that's my stomach. Check the printer."],
		"phone": ["{name}! Phone! Answer the phone!", "{name}, are you going to get that? Somebody get that. {name}, get that.", "The phone is ringing, {name}. It's for you. I didn't check. Answer it."],
		"phone_slacker": ["{name}, phone. I'd get it, but I'm sitting down."],
		"drill": ["FIRE DRILL. Everyone to the assembly point by the exit. You have twenty seconds. Leave the evidence."],
		"drill_chaos": ["FIRE DRILL! Surprise! I love these! Assembly point, twenty seconds, GO GO GO!"],
		"power": ["Who turned the lights off? Nobody move. Actually, move. Twenty seconds.", "That was the fuse. I plugged in a second kettle. Torches out, everyone."],
		"power_chaos": ["LIGHTS OUT! This is a trust exercise! Trust each other! I'm eating a sandwich!"],
		"power_back": ["And we're back. Whatever you were doing in the dark, stop."],
		"chase": ["There's a mouse in my office. There's a cat after it. Somebody do something. Not me.", "Is that the CAT? Is that a MOUSE? Hold on to your papers!", "Deadline is approaching! The cat! The cat is approaching! Mind the desks!"],
		"chase_chaos": ["RELEASE THE CAT! Wonderful! This is what I call moving paperwork!"],
		"chase_slacker": ["Something ran past. Something else ran past after it. I'm not getting up."],
		"chase_caught": ["{name} caught the cat. Put that on your timesheet. Under 'other'.", "Well held, {name}. That's the first Deadline anyone's met all year."],
		"crash": ["{name}, your computer has gone blue. Is it sad? Hold the button down or get IT.", "{name}'s computer has crashed. I only looked at it."],
		"mood_micromanager": ["Good morning. I'll be checking in. Then I'll be checking on the check-ins."],
		"mood_bureaucrat": ["Before we start: starting requires a form. I'll let that one go. Just that one."],
		"mood_chaos": ["Today we embrace the unexpected! I'm not telling you what! That's the point!"],
		"mood_slacker": ["Mm? Oh. Case. Yes. You do that. I'll be in here. Resting my eyes at you."],
		"status": ["Lead Investigator! Status update. At the intercom. Now.", "I'd like an update. From the Lead. On the intercom on the island. While I'm young.", "Status! Somebody! The Lead! Press the button and impress me."],
		"status_good": ["Hm. That was almost professional. I'll leave you alone for a bit.", "Good. GOOD. Carry on. I'm going to go and tell someone I managed that."],
		"status_meh": ["That was words. In an order. Fine. Carry on.", "I didn't love it. I didn't fall asleep either. Back to work."],
		"status_bad": ["No. No, no, no. There's a form for that kind of answer. Front desk.", "I didn't care for that at all. Form. Front desk. Three boxes."],
		"status_ignored": ["Nobody answered me. ME. That's a form, that is. Front desk."],
		"form": ["{name}, there's a form for you at the front desk. No form, no printing.", "{name}! Paperwork! Front desk! Your printing is on hold until it's filed."],
		"form_done": ["Form received. It will be filed. Under F. For form.", "Lovely penmanship. The printer is yours again."],
		"form_expired": ["I've lost interest in that form. Print what you like."],
		"pointless": ["{name}, come to the intercom. It's urgent. It isn't, but come anyway.", "Quick question for {name}. On the intercom. It'll take a second. Or an hour."],
		"pointless_done": ["Great. Great, great, great. I've already forgotten.", "That's what I thought too. Whatever you said.", "Thanks. That settles absolutely nothing."],
		"pointless_ignored": ["Never mind. I had a nap instead."],
	},
	"janitor": {
		"chat": ["Name's Mort. Thirty years I've mopped this floor. It has never once said thank you.", "I've found eleven rings, four retainers and a badge that says 'DETECTIVE'. Nobody's asked for the badge.",
			"You want to know a secret? The plant's plastic. I've been watering it since May.", "They call it a crime scene. I call it Tuesday, with extra carpet.",
			"I don't do windows. I do floors, spills and quiet judgement."],
		"dig": ["You've not touched '{dig}'. There's dust on it. I notice dust.", "Not my business, but '{dig}' is still sitting there untried. I mop around it.", "Somebody ought to have a go at '{dig}'. I would, but I've got a bucket."],
		"spill": ["Spill. I heard it land. On my way.", "Coffee. It's always coffee. Mind your feet."],
		"mopped": ["Good as new. Newer. New had crumbs.", "There. Walk on it. I dare you."],
		"sheet": ["You dropped this. I'll put it on the island, with the rest of your mess.", "Paper on my floor. Back on the island it goes."],
	},
	"receptionist": {
		"chat": ["Nobody Agency, Dolores speaking. Oh, it's you. You work here.", "I've had nine calls today. Eight were the Supervisor, asking who was calling.",
			"Take a seat. Not that one. That one's for clients. We don't have clients.", "I do crosswords, dear. Seven letters, 'without a clue'. I wrote AGENTS.",
			"I put him through to himself once. He was on hold for an hour. He said the music was lovely."],
		"call": ["{name}, line one! It's ringing, dear, that's what the noise is.", "Call for {name}! I'd take a message, but nobody ever reads them."],
		"took_call": ["Nobody Agency. No. No. Good heavens, no. Goodbye. There, all dealt with, dear.", "They hung up. I wrote it all down for you. It says 'they hung up'."],
		"visitor": ["Someone left a sealed envelope for the {role}. They wouldn't give a name. I did ask. Twice."],
		"visitor_wrong": ["That envelope's for the {role}, dear. It says so in capitals."],
		"visitor_give": ["Here you are, dear. Sealed. I only held it up to the light the once."],
		"parcel": ["Parcel for {name}! I had them leave it on your desk. No, I shan't be moving it."],
		"form": ["Forms go in the wire basket, dear. All three boxes. He checks."],
	},
	"it": {
		"chat": ["Desmond, IT. Have you tried turning it off and leaving it off?", "Your password can't be 'password'. It's 'password1'. We had a meeting.",
			"I've got four tickets open. Three are the printer. One is about the printer's attitude.", "I don't fix chairs. I've put that on a sign. Nobody reads the sign. It's on a chair.",
			"If it's plugged in, it's hardware. If it isn't, it's you."],
		"coffee": ["Is that coffee? For me? I can see through time. Point me at a computer.", "Oh, that's the good stuff. Everything is going to happen very quickly now."],
		"going": ["Blue screen? Don't touch it. You touched it, didn't you. Coming.", "Ticket opened. Ticket prioritised. I'm walking. This is me walking."],
		"fixed": ["Fixed. It was a loose thing. I tightened the thing.", "There. I turned it off and on again. That'll be four years of college."],
		"busy": ["One disaster at a time, please."],
	},
	"intern": {
		"chat": ["Hi! I'm Pip! It's my first day! It's been my first day for three weeks!", "Have you tried asking the suspect if they did it? Just nicely?",
			"I read that most crimes are done by criminals. So that narrows it down.", "I alphabetised the coffee. You're welcome!",
			"My cousin watches a lot of detective shows, and he says it's always somebody.", "If you ever need a second pair of eyes, I have two!",
			"What if the clues are a coincidence? What if everything is? Anyway, muffin?", "I'm not supposed to touch evidence any more. Or doors."],
		"spill": ["Oh no. Oh no no no. That was four coffees. Sorry! Sorry! It's slippery!", "It just jumped out of the tray! Don't run! Please don't run!"],
	},
}

## P19-03: what he asks, and how you can answer. Each status question has four kinds of reply; three are offered.
const STATUS: Array[Dictionary] = [
	{"ask": "Where are we on this case? Be specific. Or don't. Surprise me.",
		"numbers": "Four people, one board, and 73% confidence, sir.", "procedure": "All findings are being logged in the correct order, sir.",
		"drama": "Sir, this goes deeper than any of us dared to dream.", "brief": "Good. Nearly there."},
	{"ask": "What exactly have you all been doing in there?",
		"numbers": "Nineteen questions asked, eleven pages read, two biscuits.", "procedure": "Following section four of the handbook, line by line.",
		"drama": "Staring into the abyss, sir. It blinked first.", "brief": "Detecting."},
	{"ask": "The board of directors wants a word from us. What's the word?",
		"numbers": "Output is up 12% on last Tuesday.", "procedure": "Compliant. Fully compliant, with an appendix.",
		"drama": "RECKONING, sir. The word is reckoning.", "brief": "Fine."},
	{"ask": "Why should I not close this case right now and go to lunch?",
		"numbers": "Because we're on step 7 of 9, sir.", "procedure": "Closing early needs a countersigned closure request.",
		"drama": "Because somewhere out there, justice is weeping.", "brief": "Five more minutes."},
]
const POINTLESS: Array[Dictionary] = [
	{"ask": "What's another word for 'lunch'?", "options": ["Midday evidence", "Dinner, but early", "Resignation"]},
	{"ask": "Is it me, or is it Tuesday?", "options": ["It's you", "It's Tuesday", "It's both, sir"]},
	{"ask": "I've got a pigeon on my window. What should I call it?", "options": ["Gerald", "Suspect number four", "A taxi"]},
	{"ask": "If I close my eyes, does that count as a meeting?", "options": ["Only if someone takes notes", "Yes, sir", "It counts as leadership"]},
	{"ask": "Does this look infected?", "options": ["I can't see you, sir", "Yes", "Please close the blinds"]},
]
const FORM_NAMES: Array[String] = ["FORM 27-B: REQUEST TO CONTINUE WORKING", "FORM 9: APOLOGY FOR TONE", "FORM 404: FORM NOT FOUND (REPLACEMENT)"]
## Three boxes, three choices each. The first line of the form says what goes in them.
const FORM_ROWS: Array[Dictionary] = [
	{"label": "Ink", "options": ["blue ink", "black ink", "gravy"]},
	{"label": "Copies", "options": ["one copy", "three copies", "no copies"]},
	{"label": "Department", "options": ["Dept. of Forms", "Dept. of Other Forms", "Dept. of Lunch"]},
]


## Host: a random line of a set, with the blanks filled in: [text, clip id]. A set can have a version for one mood.
static func pick(who: String, set_name: String, fill: Dictionary = {}, mood: String = "") -> Array:
	var sets: Dictionary = LINES[who]
	var s := set_name
	if mood != "" and sets.has("%s_%s" % [set_name, mood]) and randf() < 0.7:
		s = "%s_%s" % [set_name, mood]
	var i := randi_range(0, (sets[s] as Array).size() - 1)
	return [str(sets[s][i]).format(fill), "%s_%s_%d" % [who, s, i]]


## Any peer: say it. The recorded clip if there is one, otherwise one mumble per word.
static func speak(from: Node3D, who: String, text: String, clip: String, volume_db: float = -4.0, reach: float = 14.0) -> void:
	if from == null or not from.is_inside_tree():
		return
	for ext: String in ["ogg", "wav"]:
		var path := "%s%s.%s" % [DIR, clip, ext]
		if clip != "" and ResourceLoader.exists(path):
			var p := AudioStreamPlayer3D.new()
			p.stream = load(path) as AudioStream
			p.volume_db = volume_db
			p.max_distance = reach
			p.bus = Sfx._bus()
			from.add_child(p)
			p.play()
			p.finished.connect(p.queue_free)
			return
	if DisplayServer.get_name() == "headless":
		return
	var tw := from.create_tween()
	for i: int in clampi(text.count(" ") + 1, 2, 12):
		tw.tween_callback(func() -> void: Sfx.play_at(from, "mumble", volume_db, reach, float(PITCH.get(who, 1.0)) * randf_range(0.88, 1.14)))
		tw.tween_interval(randf_range(0.11, 0.19))
