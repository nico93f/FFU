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
	"format", "title", "book", "genre", "about", "order", "strict", "lines", "steps", "tries"
]


## A thing to try once a strict recipe's loop is built: a few words for the
## list, and how the game knows it was done: readings of the song
## (`SongFacts.reading`) of which one changing is it, or `mix`: "solo" or
## "mute" (an instrument's SOLO or MUTE).
class Try:
	extends RefCounted
	var id: String = ""
	var label: String = ""
	## One plain fact, said the first time it is done; and the theory behind
	## it at more length, for whoever wants to read on (not shown yet).
	var fact: String = ""
	var more: String = ""
	var watch: PackedStringArray = PackedStringArray()
	var mix: String = ""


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
	var offered: Variant = fields.get("tries", [])
	if offered is Array:
		for entry: Variant in offered as Array:
			if not entry is Dictionary:
				guide.problems.append("a thing to try is written { ... }")
				continue
			var made: Try = Try.new()
			made.id = str((entry as Dictionary).get("id", ""))
			made.label = str((entry as Dictionary).get("label", ""))
			made.mix = str((entry as Dictionary).get("mix", ""))
			made.fact = str((entry as Dictionary).get("fact", ""))
			made.more = str((entry as Dictionary).get("more", ""))
			var watched: Variant = (entry as Dictionary).get("watch", [])
			if watched is Array:
				for what: Variant in watched as Array:
					made.watch.append(str(what))
					for problem: String in SongFacts.reading_problems(str(what)):
						guide.problems.append("try %s: %s" % [made.id, problem])
			guide.tries.append(made)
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
