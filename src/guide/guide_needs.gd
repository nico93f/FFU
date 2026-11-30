class_name GuideNeeds
extends RefCounted
## What a guided recipe needs of a studio (iteration 18, package F2): the
## gear it is done at, by kind, as words of its file's `needs`. A recipe's
## book in a studio without some of it stays shut and says what is missing
## (`GuideBooks.shut`).
##
## A need is the name a step gives a piece of gear (`GuideStep.gear_names()`:
## `drums`, `lug`, `chord_bar`, `laptop`, `master`, `synth_3`, the second of
## a kind `drums_2`...: the studio has it), or `synth:` and a track (a
## synthesizer on that track: `synth:keys`). Worked out from the steps
## (`of_steps`): the gear each step goes to and points at, and a synthesizer
## on every synth track its facts read (the Lug's step asks the bass for its
## groove: the Lug writes into a synthesizer on the bass). A file may write
## its own list (`needs`), which is what counts; `tests/test_what_a_studio_holds.gd`
## holds every shipped file to having at least what its steps name.

## A synthesizer on a track: this, and the track.
const ON: String = "synth:"
## How each piece of gear is said ("needs a drum machine").
const SAID: Dictionary[String, String] = {
	"drums": "a drum machine",
	"pot": "a Bop Pot",
	"laptop": "a laptop",
	"lug": "a Lug",
	"chord_bar": "a Chord Bar",
	"crank": "a Crank",
	"master": "a master",
}


## What a recipe's steps need, in the order they first name it.
static func of_steps(guide: Guide) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for step: GuideStep in guide.steps:
		_add(found, step.at)
		for pointer: GuideStep.Pointer in step.point:
			_add(found, pointer.gear)
		for fact: Dictionary in step.facts:
			for track: String in _tracks_of(fact):
				if track in StudioFacts.SYNTH_TRACKS:
					_add(found, ON + track)
	return found


## What is wrong with a list of needs: a word that names nothing a studio has.
static func problems(needs: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for need: String in needs:
		if not _known(need):
			found.append('"needs": a studio has no "%s"' % need)
	return found


## The needs a studio (`layout`, what its pieces say: `studio.layout`) does
## not have, in their order.
static func missing(needs: PackedStringArray, layout: StudioFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for need: String in needs:
		if not has(need, layout):
			found.append(need)
	return found


## Whether a studio has what one need asks for: a built instrument of that
## name, or a synthesizer on that track.
static func has(need: String, layout: StudioFacts) -> bool:
	if need.begins_with(ON):
		for synth: StudioFacts.Placed in layout.of_kind(StudioFacts.SYNTH):
			if synth.track == need.trim_prefix(ON):
				return true
		return false
	for piece: StudioFacts.Placed in layout.placed:
		if piece.built and piece.gear == need:
			return true
	return false


## The needs in plain words: "needs a drum machine, a Crank and a
## synthesizer on LEAD".
static func said(needs: PackedStringArray) -> String:
	var words: PackedStringArray = PackedStringArray()
	for need: String in needs:
		words.append(word_for(need))
	if words.size() < 2:
		return "needs %s" % "".join(words)
	return "needs %s and %s" % [", ".join(words.slice(0, -1)), words[-1]]


## One need in words: "a drum machine", "a synthesizer on KEYS 3", "SYNTH 5",
## "a second Lug".
static func word_for(need: String) -> String:
	if need.begins_with(ON):
		return "a synthesizer on %s" % need.trim_prefix(ON).to_upper().replace("_", " ")
	if SAID.has(need):
		return SAID[need]
	var first: String = GuideStep.first_of(need)
	if first != need and SAID.has(first):
		return "a second %s" % SAID[first].trim_prefix("a ")
	if StudioSynths.index_of(need) >= 0:
		return need.to_upper().replace("_", " ")
	return need


# --- inside ---


static func _add(found: PackedStringArray, gear: String) -> void:
	if not gear.is_empty() and not gear in found:
		found.append(gear)


static func _known(need: String) -> bool:
	if need.begins_with(ON):
		return need.trim_prefix(ON) in StudioFacts.SYNTH_TRACKS
	return need in GuideStep.gear_names()


## The tracks a fact reads: `tracks` (a list, or one id), or `track`.
static func _tracks_of(fact: Dictionary) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	var named: Variant = fact.get("tracks", fact.get("track", []))
	if named is Array:
		for id: Variant in named as Array:
			ids.append(str(id))
	elif named is String:
		ids.append(named as String)
	return ids
