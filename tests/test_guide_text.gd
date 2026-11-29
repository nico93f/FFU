extends TestCase
## `tools/guide_text.py`: a recipe's words out as one plain text file and
## back into its JSON, so that the user can write every line themselves. Run
## for real (the script, with Python) on a copy of each shipped recipe in a
## folder of this test's own.

const DIR: String = "res://.shots/tests/guide_text"
const TOOL: String = "res://tools/guide_text.py"


func test_every_word_goes_out_and_comes_back_unchanged() -> void:
	for guide: Guide in Guide.library():
		var before: String = _copy(guide.id)
		eq(_run("dump", guide.id), 0, "%s: its words are written out" % guide.id)
		var text: String = FileAccess.get_file_as_string("%s/%s.txt" % [DIR, guide.id])
		for kind: String in guide.lines:
			for line: String in guide.lines[kind]:
				check(text.contains(line), "%s: its %s line is in the text" % [guide.id, kind])
		for step: GuideStep in guide.steps:
			check(text.contains("[step %s]" % step.id), "a block for the step %s" % step.id)
			for words: String in [step.title, step.say, step.why, step.nailed[0], step.more]:
				check(text.contains(words), "%s, %s: %s" % [guide.id, step.id, words.left(30)])
		for each: Guide.Try in guide.tries:
			check(text.contains("[try %s]" % each.id), "a block for the thing to try %s" % each.id)
			for words: String in [each.label, each.fact, each.more]:
				check(text.contains(words), "%s, %s: %s" % [guide.id, each.id, words.left(30)])
		check(not text.contains('"facts"'), "and nothing that is not words")
		eq(_run("load", guide.id), 0, "%s: read back" % guide.id)
		var after: String = FileAccess.get_file_as_string("%s/%s.json" % [DIR, guide.id])
		check(
			JSON.parse_string(after) == JSON.parse_string(before),
			"%s: nothing changed, the words nor anything else" % guide.id
		)
		eq(Guide.from_json(after, guide.id).problems, PackedStringArray(), "and it reads clean")


func test_words_written_in_the_text_end_up_in_the_recipe() -> void:
	var before: String = _copy("house-loop")
	eq(_run("dump", "house-loop"), 0, "written out")
	var path: String = "%s/house-loop.txt" % DIR
	var text: String = FileAccess.get_file_as_string(path)
	var house: Guide = Guide.from_json(before, "house-loop")
	var kick: GuideStep = house.steps[house.index_of("kick")]
	var fill: GuideStep = house.steps[house.index_of("variation")]
	check(not fill.nudge.is_empty(), "the fill has a hint to take away")
	text = text.replace("say: %s" % kick.say, "say: Kicks on pads 1, 5, 9 and 13: go.")
	text = text.replace("done: %s" % kick.nailed[0], "done: That is a kick. | And another.")
	text = text.replace("hint: %s" % fill.nudge[0], "hint: -")
	text = text.replace("turn: %s" % house.lines["turn"][0], "turn: Built. | Now it is yours.")
	text = text.replace("fact: %s" % house.tries[0].fact, "fact: Late notes, on purpose.")
	# A line left empty is left as it was.
	text = text.replace("why: %s" % kick.why, "why:")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	eq(_run("load", "house-loop"), 0, "read back")
	var after: String = FileAccess.get_file_as_string("%s/house-loop.json" % DIR)
	var made: Guide = Guide.from_json(after, "house-loop")
	eq(made.problems, PackedStringArray(), "it reads clean")
	var now: GuideStep = made.steps[made.index_of("kick")]
	eq(now.say, "Kicks on pads 1, 5, 9 and 13: go.", "the instruction as written")
	eq(now.nailed, PackedStringArray(["That is a kick.", "And another."]), "two lines for done")
	eq(now.why, kick.why, "a line left empty in the text stays as it was")
	eq(
		made.steps[made.index_of("variation")].nudge,
		PackedStringArray(),
		"a dash takes a line away"
	)
	eq(made.lines["turn"], PackedStringArray(["Built.", "Now it is yours."]), "the turn, two lines")
	eq(made.tries[0].fact, "Late notes, on purpose.", "a thing to try's fact")
	# Everything that is not words is as it was.
	var was: Dictionary = JSON.parse_string(before)
	var is_now: Dictionary = JSON.parse_string(after)
	for index: int in (was["steps"] as Array).size():
		var one: Dictionary = was["steps"][index]
		var other: Dictionary = is_now["steps"][index]
		for field: String in ["id", "at", "point", "facts"]:
			check(one[field] == other[field], "step %s: its %s is untouched" % [one["id"], field])
	check(was["tries"][0]["watch"] == is_now["tries"][0]["watch"], "a thing to try's check too")
	eq(made.steps[2].say, house.steps[2].say, "and the other steps' words")


func test_a_text_that_names_what_is_not_there_changes_nothing() -> void:
	var before: String = _copy("boom-bap-beat")
	eq(_run("dump", "boom-bap-beat"), 0, "written out")
	var path: String = "%s/boom-bap-beat.txt" % DIR
	var text: String = FileAccess.get_file_as_string(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text.replace("[step boom]", "[step kaboom]").replace("hello:", "hello: X"))
	file.close()
	check(_run("load", "boom-bap-beat") != 0, "a step there is none of: it stops, saying so")
	eq(
		FileAccess.get_file_as_string("%s/boom-bap-beat.json" % DIR),
		before,
		"and the recipe is as it was"
	)
	check(_run("dump", "no-such-recipe") != 0, "a recipe there is none of")


# --- helpers ---


## A copy of a shipped recipe in this test's folder; its text.
func _copy(id: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var text: String = FileAccess.get_file_as_string("%s/%s.json" % [Guide.DIR, id])
	var file: FileAccess = FileAccess.open("%s/%s.json" % [DIR, id], FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return text


## Run the script on a recipe in this test's folder; its exit code.
func _run(what: String, id: String) -> int:
	var args: PackedStringArray = PackedStringArray(
		[
			ProjectSettings.globalize_path(TOOL),
			what,
			id,
			ProjectSettings.globalize_path(DIR),
		]
	)
	# (What it prints is kept out of the test's own output.)
	var printed: Array = []
	return OS.execute("python3", args, printed, true)
