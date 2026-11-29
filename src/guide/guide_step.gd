class_name GuideStep
extends RefCounted
## One step of a guided recipe (`Guide`), as data: what the player is told,
## and how the game knows it is done.
##
## A **structure** step is done when the song says so: every one of its
## `facts` (`SongFacts`) holds. A **taste** step is the player's: it is done
## when they say so, or once something it watches (`watch`, readings of
## `SongFacts`) has changed and been left alone a moment.
##
## What a structure step is about (`about`: readings of `SongFacts`) tells
## the follower whether a change to the song was the player working on it.
##
## Where it happens is the name of a piece of the studio's gear (`at`, a
## variable of `Studio`: `drums`, `pot`, `laptop`, `lug`, `chord_bar`,
## `crank`, `keyboard`), and what to press there is a list of pointers
## (`point`), each for one piece of gear: its `parts` by id, or the `hits` a
## drum machine's pads should get (a track and steps of a bar). Whoever
## speaks for the recipe (`GuideVoice`) decides how to show them.

const STRUCTURE: StringName = &"structure"
const TASTE: StringName = &"taste"
## Every field a step may have in a recipe's file.
const FIELDS: PackedStringArray = [
	"id",
	"kind",
	"title",
	"say",
	"why",
	"nailed",
	"own_way",
	"nudge",
	"at",
	"point",
	"facts",
	"watch",
	"hear",
	"heard",
	"yours",
	"small",
	"big"
]
## How many bars the player is held to listen once a step of a strict recipe
## is done, when the step does not say.
const HEAR_BARS: int = 1
## The studio's gear a step can send the player to: variables of `Studio`.
const GEAR: PackedStringArray = ["drums", "pot", "laptop", "lug", "chord_bar", "crank", "keyboard"]


## Something to point at on one piece of gear.
class Pointer:
	extends RefCounted
	## The gear, by its name in `Studio`.
	var gear: String = ""
	## Parts of it by id, in the order they are pressed.
	var parts: PackedStringArray = PackedStringArray()
	## Or hits for a drum machine's pads: the track, and the steps of a bar
	## that should have one. A pad is pointed at until its hit is there.
	var hit_track: StringName = &""
	var hit_steps: PackedInt32Array = PackedInt32Array()
	## The keys of the computer keyboard that do the same, by name ("Y", "4"):
	## the only ones that work while a strict recipe holds the gear to the step.
	var keys: PackedInt32Array = PackedInt32Array()


## Its name inside its recipe: kept with what is done, so unique there.
var id: String = ""
var kind: StringName = STRUCTURE
## A few words, shown big: "FOUR ON THE FLOOR".
var title: String = ""
## What to do, and where.
var say: String = ""
## One line of why.
var why: String = ""
## What is said the moment it is done just as asked, when it came true
## another way, and as a hint after a long while: lines to choose from. Empty:
## the recipe's, or the usual ones (`GuideLines`).
var nailed: PackedStringArray = PackedStringArray()
var own_way: PackedStringArray = PackedStringArray()
var nudge: PackedStringArray = PackedStringArray()
## The gear to go to, or "" for anywhere.
var at: String = ""
var point: Array[Pointer] = []
## Structure: every one of these holds.
var facts: Array[Dictionary] = []
## Taste: readings of the song; one changing is the player at work.
var watch: PackedStringArray = PackedStringArray()
## A strict recipe's three beats (iteration 11, package B). Once the step is
## done the player is held to listen for `hear` bars (0: not at all) while
## the sidekick says `heard` (what they are hearing); then it is theirs, and
## the sidekick says `yours` (what to try). `small` and `big` are its words
## when they change it a little, or into something else (else the recipe's,
## or the usual ones).
var hear: int = HEAR_BARS
var heard: PackedStringArray = PackedStringArray()
var yours: PackedStringArray = PackedStringArray()
var small: PackedStringArray = PackedStringArray()
var big: PackedStringArray = PackedStringArray()

## What its facts are about, worked out once.
var _about: PackedStringArray = PackedStringArray()


func is_taste() -> bool:
	return kind == TASTE


## What it is about, as readings of the song: for a taste step what it
## watches, for a structure step what its facts read.
func about() -> PackedStringArray:
	if is_taste():
		return watch
	if _about.is_empty():
		for fact: Dictionary in facts:
			for reading: String in SongFacts.about(fact):
				if not reading in _about:
					_about.append(reading)
	return _about


## How far along it is on a song, 0 to 1: the least of its facts. (A taste
## step is never done by the song.)
func progress(song: Song, playing: bool) -> float:
	if facts.is_empty():
		return 0.0
	var least: float = 1.0
	for fact: Dictionary in facts:
		least = minf(least, SongFacts.progress(song, fact, playing))
	return least


## How many notes more than its facts ask for are there.
func spare(song: Song) -> int:
	var extra: int = 0
	for fact: Dictionary in facts:
		extra += SongFacts.spare(song, fact)
	return extra


## What to point at on a piece of gear, or null.
func pointer_for(gear: String) -> Pointer:
	for pointer: Pointer in point:
		if pointer.gear == gear:
			return pointer
	return null


## Read one from a recipe's file. What is wrong with it is added to
## `problems`, each line starting with `where`.
static func read(data: Variant, where: String, problems: PackedStringArray) -> GuideStep:
	var step: GuideStep = GuideStep.new()
	if not data is Dictionary:
		problems.append("%s is not a step" % where)
		return step
	var fields: Dictionary = data
	for field: String in fields:
		if not field in FIELDS:
			problems.append('%s: a step has no "%s"' % [where, field])
	step.id = str(fields.get("id", ""))
	step.kind = StringName(str(fields.get("kind", STRUCTURE)))
	step.title = str(fields.get("title", ""))
	step.say = str(fields.get("say", ""))
	step.why = str(fields.get("why", ""))
	step.nailed = GuideLines.read(fields.get("nailed", []))
	step.own_way = GuideLines.read(fields.get("own_way", []))
	step.nudge = GuideLines.read(fields.get("nudge", []))
	step.at = str(fields.get("at", ""))
	step.hear = int(fields.get("hear", HEAR_BARS))
	step.heard = GuideLines.read(fields.get("heard", []))
	step.yours = GuideLines.read(fields.get("yours", []))
	step.small = GuideLines.read(fields.get("small", []))
	step.big = GuideLines.read(fields.get("big", []))
	for needed: String in ["id", "title", "say", "why"]:
		if str(fields.get(needed, "")).is_empty():
			problems.append('%s: no "%s"' % [where, needed])
	if not step.kind in [STRUCTURE, TASTE]:
		problems.append('%s: a step is "structure" or "taste", not "%s"' % [where, step.kind])
	if not step.at.is_empty() and not step.at in GEAR:
		problems.append('%s: the studio has no "%s"' % [where, step.at])
	step._read_done(fields, where, problems)
	step._read_point(fields.get("point", []), where, problems)
	return step


func _read_done(fields: Dictionary, where: String, problems: PackedStringArray) -> void:
	var listed: Variant = fields.get("facts", [])
	if listed is Array:
		for fact: Variant in listed as Array:
			if not fact is Dictionary:
				problems.append("%s: a fact is written { ... }" % where)
				continue
			facts.append(fact)
			for problem: String in SongFacts.problems(fact):
				problems.append("%s: %s" % [where, problem])
	var watched: Variant = fields.get("watch", [])
	if watched is Array:
		for what: Variant in watched as Array:
			watch.append(str(what))
			for problem: String in SongFacts.reading_problems(str(what)):
				problems.append("%s: %s" % [where, problem])
	if is_taste() and not facts.is_empty():
		problems.append("%s: a taste step is the player's: it has no facts" % where)
	if not is_taste() and facts.is_empty():
		problems.append("%s: a structure step needs facts, or nothing ever ticks it" % where)
	if not is_taste() and not watch.is_empty():
		problems.append("%s: only a taste step watches" % where)


func _read_point(listed: Variant, where: String, problems: PackedStringArray) -> void:
	if not listed is Array:
		problems.append('%s: "point" is a list' % where)
		return
	for entry: Variant in listed as Array:
		if not entry is Dictionary:
			problems.append("%s: a pointer is written { ... }" % where)
			continue
		var fields: Dictionary = entry
		var pointer: Pointer = Pointer.new()
		pointer.gear = str(fields.get("gear", ""))
		if not pointer.gear in GEAR:
			problems.append('%s: the studio has no "%s" to point at' % [where, pointer.gear])
		var parts: Variant = fields.get("parts", [])
		if parts is Array:
			for part: Variant in parts as Array:
				pointer.parts.append(str(part))
		var hits: Variant = fields.get("hits", null)
		if hits is Dictionary:
			pointer.hit_track = StringName(str((hits as Dictionary).get("track", "")))
			var steps: Variant = (hits as Dictionary).get("steps", [])
			if steps is Array:
				for step: Variant in steps as Array:
					pointer.hit_steps.append(int(step))
			if pointer.hit_steps.is_empty() or pointer.hit_track == &"":
				problems.append('%s: "hits" wants a track and steps' % where)
		var keys: Variant = fields.get("keys", [])
		if keys is Array:
			for key: Variant in keys as Array:
				var code: int = OS.find_keycode_from_string(str(key))
				if code == KEY_NONE:
					problems.append('%s: there is no key "%s"' % [where, key])
				pointer.keys.append(code)
		if pointer.parts.is_empty() and pointer.hit_steps.is_empty():
			problems.append('%s: a pointer wants "parts" or "hits"' % where)
		for field: String in fields:
			if not field in ["gear", "parts", "hits", "keys"]:
				problems.append('%s: a pointer has no "%s"' % [where, field])
		point.append(pointer)
