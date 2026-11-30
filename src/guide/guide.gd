class_name Guide
extends RefCounted
## A guided recipe, as data: steps that walk the player through making
## music, each with its words and with what makes it done (`GuideStep`). It
## is a plain file, `guides/<id>.json`, with no code in it: a new recipe is a
## new file. See "As built by package A" in docs/specs/15-guided-recipes.md
## for the format.
##
## (In code a guided recipe is a `Guide`: "recipe" already means an alien's
## recipe, `AlienBreed`, and the song factory's recipes of presses.)
##
## A guide only says what there is to do. Following one (which step the
## player is on, what is done) is `GuideFollower`; showing it is a
## `GuideVoice`.

## The format this reads and writes.
const FORMAT: int = 1
## Where the recipes that ship are.
const DIR: String = "res://guides"
const EXTENSION: String = "json"
## Every field a recipe's file may have.
const FIELDS: PackedStringArray = [
	"format",
	"title",
	"book",
	"genre",
	"about",
	"order",
	"strict",
	"needs",
	"lines",
	"steps",
	"tries"
]

## What a thing to try can be that is not read from the song (`Try.did`): an
## instrument's SOLO or MUTE going on, the Crank's SHAPE or RATE changed, the
## Chord Bar's COLOUR moved.
const DEEDS: PackedStringArray = ["solo", "mute", "crank", "colour"]
const TRY_FIELDS: PackedStringArray = ["id", "label", "fact", "more", "watch", "did", "at"]


## A thing to try once a strict recipe's loop is built: a few words for the
## list, and how the game knows it was done: readings of the song
## (`SongFacts.reading`: `swing`, `sound:bass`, `notes:keys`...) of which
## one changing is it, or `did`, one of `DEEDS`, which the studio's gear says
## (`Guides`).
class Try:
	extends RefCounted
	var id: String = ""
	var label: String = ""
	## One plain fact, said the first time it is done; and the theory behind
	## it at more length, for whoever wants to read on (not shown yet).
	var fact: String = ""
	var more: String = ""
	var watch: PackedStringArray = PackedStringArray()
	var did: String = ""
	## The studio's gear it is done at (names as a step's `at`), or none for
	## anywhere: at an instrument the list shows only what can be done there.
	var at: PackedStringArray = PackedStringArray()

	## Whether it can be done at that piece of gear ("": on foot, where the
	## whole list is shown).
	func is_at(gear: String) -> bool:
		return gear.is_empty() or at.is_empty() or gear in at

	## Read one from a recipe's file; what is wrong with it goes to `problems`.
	static func read(entry: Variant, problems: PackedStringArray) -> Try:
		var made: Try = Try.new()
		if not entry is Dictionary:
			problems.append("a thing to try is written { ... }")
			return made
		var fields: Dictionary = entry
		made.id = str(fields.get("id", ""))
		made.label = str(fields.get("label", ""))
		made.did = str(fields.get("did", ""))
		made.at = GuideLines.read(fields.get("at", []))
		for gear: String in made.at:
			if not gear in GuideStep.gear_names():
				problems.append('the thing to try "%s": the studio has no "%s"' % [made.id, gear])
		made.fact = str(fields.get("fact", ""))
		made.more = str(fields.get("more", ""))
		var where: String = 'the thing to try "%s"' % made.id
		for field: String in fields:
			if not field in TRY_FIELDS:
				problems.append('%s has no "%s"' % [where, field])
		if made.id.is_empty() or made.label.is_empty():
			problems.append('%s needs an "id" and a "label"' % where)
		var watched: Variant = fields.get("watch", [])
		if watched is Array:
			for what: Variant in watched as Array:
				made.watch.append(str(what))
				for problem: String in SongFacts.reading_problems(str(what)):
					problems.append("%s: %s" % [where, problem])
		if not made.did.is_empty() and not made.did in DEEDS:
			problems.append('%s: nothing says "%s" was done' % [where, made.did])
		if made.did.is_empty() == made.watch.is_empty():
			problems.append('%s wants "watch" or "did", one of them' % where)
		return made


## Its file's name without the ending: what `--guide=` and the list call it.
var id: String = ""
var title: String = ""
## What is printed on its book: "How to Make House Music". Its title, if the
## file gives none.
var book: String = ""
## The kind of music it makes, in a word: "house".
var genre: String = ""
## A line on what the player ends up with.
var about: String = ""
## Where its book stands on the shelf, lowest first.
var order: int = 0
## A strict recipe has two parts (iteration 11, package B). By the book:
## its steps in a row, each done only when exactly what it asks is in the
## song, never put aside. Then, once the last one lands, it is the player's:
## no steps, a list of things to try (`tries`), none required. A loose one
## is followed as in package A.
var strict: bool = false
## The studio's gear it is done at, by kind (`GuideNeeds`: `drums`, `lug`,
## `synth:keys`...): its file's `needs`, or worked out from its steps. Its
## book stays shut in a studio without some of it (iteration 18, package F2).
var needs: PackedStringArray = PackedStringArray()
var tries: Array[Try] = []
## What the sidekick says at each kind of moment, where the recipe has lines
## of its own (`GuideLines.KINDS`).
var lines: Dictionary[String, PackedStringArray] = {}
var steps: Array[GuideStep] = []
## What was wrong with its file, a line each. A recipe with problems is still
## read as far as it goes.
var problems: PackedStringArray = PackedStringArray()


## The step with that id, or -1.
func index_of(step_id: String) -> int:
	for index: int in steps.size():
		if steps[index].id == step_id:
			return index
	return -1


## Read a recipe from its text. Null, if it is not a recipe at all.
static func from_json(text: String, called: String = "") -> Guide:
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		return null
	var fields: Dictionary = data
	var guide: Guide = Guide.new()
	guide.id = called
	if int(fields.get("format", 0)) != FORMAT:
		guide.problems.append(
			"format %s is not one this game reads (%d)" % [fields.get("format"), FORMAT]
		)
	for field: String in fields:
		if not field in FIELDS:
			guide.problems.append('a recipe has no "%s"' % field)
	guide.title = str(fields.get("title", ""))
	guide.genre = str(fields.get("genre", ""))
	guide.about = str(fields.get("about", ""))
	guide.order = int(fields.get("order", 0))
	guide.strict = bool(fields.get("strict", false))
	if guide.title.is_empty():
		guide.problems.append('no "title"')
	guide.book = str(fields.get("book", guide.title))
	var said: Variant = fields.get("lines", {})
	if said is Dictionary:
		for kind: String in said as Dictionary:
			if not kind in GuideLines.KINDS:
				guide.problems.append('the sidekick has no moment called "%s"' % kind)
			guide.lines[kind] = GuideLines.read((said as Dictionary)[kind])
	else:
		guide.problems.append('"lines" is written { ... }')
	var listed: Variant = fields.get("steps", [])
	if not listed is Array or (listed as Array).is_empty():
		guide.problems.append("no steps")
		return guide
	var seen: Dictionary[String, bool] = {}
	for entry: Variant in listed as Array:
		var where: String = "step %d" % (guide.steps.size() + 1)
		var step: GuideStep = GuideStep.read(entry, where, guide.problems)
		if seen.has(step.id):
			guide.problems.append('%s: another step is called "%s" already' % [where, step.id])
		seen[step.id] = true
		guide.steps.append(step)
	if fields.has("needs"):
		guide.needs = GuideLines.read(fields["needs"])
		guide.problems.append_array(GuideNeeds.problems(guide.needs))
	else:
		guide.needs = GuideNeeds.of_steps(guide)
	var offered: Variant = fields.get("tries", [])
	if offered is Array:
		for entry: Variant in offered as Array:
			guide.tries.append(Try.read(entry, guide.problems))
	if not guide.strict and not guide.tries.is_empty():
		guide.problems.append("only a strict recipe has things to try")
	return guide


## Read a recipe from a file. Null, if there is no such file or it is not a
## recipe.
static func load_file(path: String) -> Guide:
	if not FileAccess.file_exists(path):
		return null
	return from_json(FileAccess.get_file_as_string(path), path.get_file().get_basename())


## The recipe called `id`, of the ones that ship. Null if there is none.
static func find(wanted: String) -> Guide:
	return load_file("%s/%s.%s" % [DIR, wanted, EXTENSION])


## Every recipe that ships, in the list's order.
static func library(dir: String = DIR) -> Array[Guide]:
	var found: Array[Guide] = []
	var files: PackedStringArray = PackedStringArray()
	var folder: DirAccess = DirAccess.open(dir)
	if folder != null:
		files = folder.get_files()
	for file: String in files:
		if file.get_extension() != EXTENSION:
			continue
		var guide: Guide = load_file(dir.path_join(file))
		if guide != null:
			found.append(guide)
	found.sort_custom(
		func(a: Guide, b: Guide) -> bool:
			return a.order < b.order if a.order != b.order else a.id < b.id
	)
	return found
