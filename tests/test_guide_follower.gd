extends TestCase
## Following a guided recipe, on songs built in code: the recipes that ship
## read clean and keep to the box's budgets; a strict recipe (by the book,
## then yours: both shipped ones are) lands its steps in a row, never puts
## one aside, says once that a press was not the step's, turns when the last
## step lands and ticks its things to try; a loose one (package A's way,
## kept for a recipe that wants it) ticks steps in order and out of it,
## notices the player drifting, has taste steps; the nudge, a new song; and
## what the sidekick says about each (`GuideTalk`), heard through a voice
## that only writes it down.

## A small strict recipe: three steps and three things to try.
const STRICT: String = """{
"format": 1, "title": "Strict beat", "genre": "test", "strict": true,
"lines": {"hello": ["HELLO"], "hold_on": ["NOT THIS"], "turn": ["BUILT", "YOURS NOW"],
 "yours": ["TRY THESE"], "put_back": ["BACK"]},
"steps": [
 {"id": "kick", "title": "Kicks", "say": "kicks", "why": "because", "at": "drums",
  "nailed": ["KICK DONE"],
  "facts": [{"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4, 8, 12]}]},
 {"id": "clap", "title": "Claps", "say": "claps", "why": "because", "at": "drums",
  "nailed": ["CLAP DONE"],
  "facts": [{"fact": "hits_on", "tracks": ["clap"], "steps": [4, 12]}]},
 {"id": "tempo", "title": "Tempo", "say": "tempo", "why": "because", "settle": 1.0,
  "facts": [{"fact": "tempo_between", "min": 118, "max": 130}]}
],
"tries": [
 {"id": "swing", "label": "Swing", "fact": "SWING FACT", "watch": ["swing"], "at": ["drums"]},
 {"id": "toms", "label": "Toms", "fact": "TOM FACT", "watch": ["notes:tom"]},
 {"id": "solo", "label": "Solo", "did": "solo", "at": ["lug"]}
]}"""

## A small loose recipe: two structure steps at the drum machine, a taste
## step, and a structure step that is one knob.
const RECIPE: String = """{
"format": 1, "title": "Test beat", "genre": "test",
"lines": {"hello": ["HELLO"], "done": ["DONE"], "done_own": ["DONE, YOUR WAY"]},
"steps": [
 {"id": "kick", "title": "Kicks", "say": "kicks", "why": "because", "at": "drums",
  "nailed": ["KICK NAILED"], "own_way": ["KICK OWN WAY"], "nudge": ["KICK HINT"],
  "facts": [{"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4, 8, 12]}]},
 {"id": "clap", "title": "Claps", "say": "claps", "why": "because", "at": "drums",
  "facts": [{"fact": "hits_on", "tracks": ["clap", "snare"], "steps": [4, 12]}]},
 {"id": "swing", "kind": "taste", "title": "Swing", "say": "swing", "why": "because",
  "watch": ["swing"]},
 {"id": "tempo", "title": "Tempo", "say": "tempo", "why": "because",
  "facts": [{"fact": "tempo_between", "min": 118, "max": 130}]}
]}"""
const KICK: int = 0
const CLAP: int = 1
const SWING: int = 2
const TEMPO: int = 3


## A voice that writes down what it is told to say.
class Recorder:
	extends GuideVoice
	var spoken: Array[String] = []
	var moods: Array[StringName] = []
	var briefs: Array[String] = []
	## The lists of things to try it was given: the line over each, and how
	## many of its things were done.
	var offers: Array[String] = []
	var opened: int = 0
	var closed: int = 0

	func open(_guide: Guide) -> void:
		opened += 1

	func speak(text: String, mood: StringName) -> void:
		spoken.append(text)
		moods.append(mood)

	func brief(step: GuideStep, _number: int, _total: int) -> void:
		briefs.append(step.id)

	func offer(say: String, tries: Array[Guide.Try], done: PackedByteArray) -> void:
		offers.append("%s %d/%d" % [say, done.count(1), tries.size()])

	func close() -> void:
		closed += 1


var _song: Song
var _follower: GuideFollower
var _revision: int = 0
## What the follower said happened, in order: "landed kick NAILED",
## "drifted kick", "stuck kick", "finished own", "started over".
var _heard: Array[String] = []


func test_every_recipe_that_ships_reads_clean() -> void:
	var library: Array[Guide] = Guide.library()
	check(library.size() >= 2, "a house loop and a second one, at least")
	eq(library[0].id, "house-loop", "the house loop first")
	var seen: Dictionary[String, bool] = {}
	for guide: Guide in library:
		eq(guide.problems, PackedStringArray(), "%s has nothing wrong with it" % guide.id)
		check(not seen.has(guide.book), "%s has a title of its own on its book" % guide.id)
		seen[guide.book] = true
		check(guide.strict, "%s is by the book, then the player's" % guide.id)
		check(guide.tries.size() >= 2, "%s has things to try once it is built" % guide.id)
		check(guide.tries.size() <= 8, "%s: no more than the box lists on foot" % guide.id)
		for step: GuideStep in guide.steps:
			var where: String = "%s, %s" % [guide.id, step.id]
			# The box holds two or three rows, not a paragraph.
			check(
				step.say.length() <= 68,
				"%s: what to do fits a row (%d)" % [where, step.say.length()]
			)
			check(step.why.length() <= 84, "%s: why fits a row (%d)" % [where, step.why.length()])
			check(step.title.length() <= 20, "%s: a title of a few words" % where)
			for line: String in step.nailed + step.own_way + step.nudge:
				check(line.length() <= 130, "%s: a line of its own fits two rows" % where)
			check(not step.is_taste(), "%s is checked by the song, not left to a key" % where)
			eq(step.nailed.size(), 1, "%s: one plain line for when it is done" % where)
			check(
				step.more.length() > 80, "%s: the theory behind it is kept, at more length" % where
			)
			check(not step.at.is_empty(), "%s says where it is done" % where)
			check(step.pointer_for(step.at) != null, "%s points at something there" % where)
		for each: Guide.Try in guide.tries:
			var where: String = "%s, the thing to try %s" % [guide.id, each.id]
			# Two columns of the box: a few words each.
			check(each.label.length() <= 34, "%s: its label fits a column" % where)
			check(not each.fact.is_empty(), "%s: a fact to say when it is done" % where)
			check(each.fact.length() <= 130, "%s: which fits two rows" % where)
			check(each.more.length() > 80, "%s: and the theory behind it" % where)
		for kind: String in guide.lines:
			for line: String in guide.lines[kind]:
				check(line.length() <= 130, "%s: its %s line fits two rows" % [guide.id, kind])
		for kind: String in ["hello", "hold_on", "turn", "yours", "put_back"]:
			check(guide.lines.has(kind), "%s has a line of its own for %s" % [guide.id, kind])
	for kind: String in GuideLines.KINDS:
		check(not GuideLines.of(null, kind).is_empty(), "something to say for %s" % kind)
		for line: String in GuideLines.of(null, kind):
			check(line.length() <= 130, "the usual %s line fits two rows" % kind)
	var house: Guide = Guide.find("house-loop")
	eq(house.steps.size(), 11, "the house loop is eleven steps")
	eq(house.tries.size(), 8, "and eight things to try")
	# At an instrument the box lists only what is done there: two rows of two.
	for gear: String in GuideStep.gear_names():
		for guide: Guide in library:
			var there: int = 0
			for each: Guide.Try in guide.tries:
				there += 1 if each.is_at(gear) else 0
			check(
				there <= 4, "%s at the %s: no more than four to list (%d)" % [guide.id, gear, there]
			)
	check(Guide.find("no-such-recipe") == null, "a recipe there is none of")


func test_a_recipe_written_wrongly_says_what_is_wrong() -> void:
	check(Guide.from_json("[1, 2]") == null, "not a recipe at all")
	var bad: Guide = Guide.from_json(
		(
			'{"format": 7, "colour": 1, "lines": {"goodbye": ["x"]}, "steps": ['
			+ '{"id": "a", "title": "A", "say": "s", "why": "w", "at": "bathroom",'
			+ ' "facts": [{"fact": "hits_in"}], "point": [{"gear": "drums"}]},'
			+ '{"id": "a", "kind": "taste", "title": "B", "say": "s", "why": "w",'
			+ ' "facts": [{"fact": "playing"}], "watch": ["smell"]},'
			+ '{"id": "c", "kind": "dance", "title": "C", "say": "s"}]}'
		)
	)
	var said: String = "\n".join(bad.problems)
	for word: String in [
		"format",
		"colour",
		"goodbye",
		"title",
		"bathroom",
		"hits_in",
		"a pointer wants",
		"already",
		"taste step is the player's",
		"smell",
		"dance",
		'no "why"',
		"needs facts"
	]:
		check(said.contains(word), "it says so: %s" % word)
	eq(bad.steps.size(), 3, "and is read as far as it goes")
	# Things to try, written wrongly.
	var tries: Guide = Guide.from_json(
		(
			'{"format": 1, "title": "T", "steps": [{"id": "a", "title": "A", "say": "s",'
			+ ' "why": "w", "facts": [{"fact": "playing"}]}], "tries": ['
			+ '{"id": "one", "label": "One", "watch": ["smell"], "size": 3},'
			+ '{"id": "two", "label": "Two"},'
			+ '{"id": "three", "label": "Three", "did": "juggle", "at": ["bathroom"]},'
			+ '{"label": "Four", "watch": ["swing"], "did": "solo"}, 7]}'
		)
	)
	said = "\n".join(tries.problems)
	for word: String in [
		"smell",
		"size",
		'wants "watch" or "did"',
		"juggle",
		"bathroom",
		'needs an "id"',
		"is written",
		"only a strict recipe"
	]:
		check(said.contains(word), "it says so: %s" % word)
	eq(tries.tries.size(), 5, "and they are read as far as they go")


func test_by_the_book_the_steps_land_in_a_row_once_the_song_is_left_alone() -> void:
	_begin(2.0, STRICT)
	eq(_follower.current, 0, "the first step is on the table")
	_hit(&"kick", [0, 4, 8])
	near(_follower.progress(0), 0.75, 0.001, "three kicks: three quarters of the way")
	_hit(&"kick", [12])
	eq(_heard, [], "the fourth, this very moment: not yet")
	_wait(GuideStep.SETTLE + 0.05)
	eq(_heard, ["landed kick NAILED"], "left alone a moment: done, by itself")
	eq(_follower.current, 1, "and the next step comes up, with no key pressed")
	check(not _follower.agree(), "there is nothing to agree to: no key moves it on")
	eq(_follower.current, 1, "the step stays")
	_hit(&"clap", [4, 12])
	_wait(GuideStep.SETTLE + 0.05)
	eq(_heard.back(), "landed clap NAILED", "the claps")
	# A knob still being turned does not land its step: this one waits a second.
	for bpm: int in [119, 121, 123, 124]:
		_song.tempo = bpm
		_changed(0.4)
	eq(_follower.current, 2, "in range, and still turning: not yet")
	_wait(0.7)
	eq(_follower.current, 2, "its own settle is longer than the usual")
	_wait(0.4)
	eq(
		_heard.slice(-2),
		["landed tempo NAILED", "turned"],
		"left alone: the last step, and the turn"
	)
	check(_follower.yours, "it is the player's now")
	eq(_follower.current, -1, "no step on the table")
	check(not _follower.is_over(), "and it is not over: nothing ends it")
	check(_follower.snapshot != null, "the loop as built is kept")
	eq(_follower.snapshot.song.tempo, 124.0, "as it stood at the turn")
	check(not "finished" in _heard, "it never finishes")


func test_by_the_book_nothing_is_put_aside_and_a_wrong_press_is_said_once() -> void:
	_begin(2.0, STRICT)
	# The old cascade: a knob turned twenty times while a step is open.
	for turn: int in 20:
		_song.track(&"bass").params["cutoff"] = 400.0 + turn * 50.0
		_changed(0.7)
	eq(_heard, ["strayed kick"], "said once that it is not the step, and nothing else happens")
	eq(_follower.current, 0, "the step stays on the table")
	eq(_follower.count(GuideFollower.Mark.ASIDE), 0, "nothing is put aside")
	eq(_follower.count(GuideFollower.Mark.OPEN), 3, "every step is open")
	eq(_follower.drifts, 0, "nobody drifted")
	_hit(&"snare", [4, 12])
	_hit(&"tom", [1, 2, 3, 5])
	eq(_heard, ["strayed kick"], "nor for hits nobody asked for")
	# Fumbling on the step's own row is the player on the step.
	_begin(2.0, STRICT)
	_hit(&"kick", [0, 3, 5])
	eq(_heard, [], "wrong pads of the kick row: not a word")
	# Nothing is remarked on while the step has only just come up.
	_begin(0.2, STRICT)
	_hit(&"snare", [1, 2])
	eq(_heard, [], "the first second and a half are grace")
	_wait(GuideFollower.DRIFT_GRACE)
	_hit(&"snare", [3])
	eq(_heard, ["strayed kick"], "after it, it is said")
	# Each step has its one.
	_hit(&"kick", [0, 4, 8, 12])
	_wait(GuideStep.SETTLE + 0.05)
	_wait(GuideFollower.DRIFT_GRACE)
	_hit(&"snare", [5])
	_hit(&"snare", [6])
	eq(
		_heard,
		["strayed kick", "landed kick NAILED", "strayed clap"],
		"on the next step, once again"
	)


func test_by_the_book_a_later_step_done_early_is_already_done() -> void:
	_begin(2.0, STRICT)
	_hit(&"clap", [4])
	_hit(&"clap", [12])
	eq(_heard, ["landed clap ALREADY"], "the claps before the kicks: ticked at once, as already")
	eq(_follower.current, 0, "the kicks are still on the table")
	_hit(&"kick", [0, 4, 8, 12])
	_wait(GuideStep.SETTLE + 0.05)
	eq(_heard.back(), "landed kick NAILED", "then the kicks")
	eq(_follower.current, 2, "and the step after the claps comes up")
	# Done stays done.
	_song.track(&"kick").remove(12)
	_changed()
	eq(_follower.marks[0], GuideFollower.Mark.DONE, "a kick taken away again un-ticks nothing")
	eq(_follower.current, 2, "the step on the table stays")
	# A song that holds it all: everything at once, and the turn.
	_begin(2.0, STRICT)
	_song.tempo = 124.0
	for step: int in [0, 4, 8, 12]:
		_song.track(&"kick").put(Note.new(step))
	for step: int in [4, 12]:
		_song.track(&"clap").put(Note.new(step))
	_changed()
	eq(_heard, ["landed clap ALREADY tempo ALREADY"], "the later ones at once")
	_wait(GuideStep.SETTLE + 0.05)
	eq(
		_heard.slice(-2),
		["landed kick NAILED", "turned"],
		"then the one on the table, and the turn"
	)


func test_then_it_is_yours_the_things_to_try_tick_once_each() -> void:
	_begin(2.0, STRICT)
	_follower.did("solo")
	_song.swing = 0.1
	_changed()
	eq(_heard, ["strayed kick"], "before the turn nothing is a thing to try")
	_build_strict()
	eq(_follower.tried_marks, PackedByteArray([0, 0, 0]), "three things to try, none done")
	_song.swing = 0.3
	_changed()
	eq(_heard.back(), "tried swing", "the swing moved: its item")
	_song.swing = 0.4
	_changed()
	eq(_heard.back(), "tried swing", "once")
	_hit(&"snare", [1])
	eq(_heard.back(), "tried swing", "a snare is no item of this recipe")
	_hit(&"tom", [3])
	eq(_heard.back(), "tried toms", "a tom is")
	_follower.did("mute")
	eq(_heard.back(), "tried toms", "nothing here asks for a mute")
	_follower.did("solo")
	eq(_heard.back(), "tried solo", "the gear says something was soloed")
	eq(_follower.tried_marks, PackedByteArray([1, 1, 1]), "all three")
	check(_follower.yours and not _follower.is_over(), "and it goes on being theirs")
	_follower.skip()
	check(_follower.yours, "there is no step to skip")
	# A new song starts the recipe over, the list with it.
	_song = Song.new()
	_song.tempo = 100.0
	_changed()
	eq(_heard.back(), "started over", "another song altogether")
	check(not _follower.yours, "by the book again")
	eq(_follower.current, 0, "from the first step")
	eq(_follower.tried_marks, PackedByteArray([0, 0, 0]), "and nothing tried")
	check(_follower.snapshot == null, "no loop is kept")


func test_a_step_whose_check_cannot_come_true_can_be_skipped() -> void:
	_begin(2.0, STRICT)
	_follower.skip()
	eq(_heard, ["landed kick SAID_SO"], "skipped: on to the next")
	eq(_follower.current, 1, "the next step")
	_follower.skip()
	_follower.skip()
	eq(_heard.back(), "turned", "the last one skipped: the turn all the same")
	# A loose recipe has no such way.
	_begin()
	_follower.skip()
	eq(_heard, [], "only a strict one")


func test_what_the_sidekick_says_by_the_book_and_after() -> void:
	_begin(2.0, STRICT)
	var voice: Recorder = Recorder.new()
	var talk: GuideTalk = GuideTalk.new(_follower.guide, _follower, voice)
	talk.open(false)
	for frame: int in 3:
		talk.advance(30.0)
	eq(voice.spoken, ["HELLO"], "hello")
	eq(voice.briefs, ["kick"], "then the first step")
	_wait(GuideFollower.DRIFT_GRACE)
	_hit(&"snare", [4])
	_hit(&"snare", [12])
	for frame: int in 3:
		talk.advance(30.0)
	eq(voice.spoken.back(), "NOT THIS", "a press that is not the step's: said, once")
	eq(voice.spoken.count("NOT THIS"), 1, "once")
	eq(voice.briefs.back(), "kick", "and the step is put on the table again")
	_hit(&"kick", [0, 4, 8, 12])
	_wait(GuideStep.SETTLE + 0.05)
	for frame: int in 3:
		talk.advance(30.0)
	eq(voice.spoken.back(), "KICK DONE", "the step's own plain line")
	eq(voice.briefs.back(), "clap", "then the next instruction, by itself")
	check(not talk.skip(), "nothing is being said: F2 has nothing to read on from")
	eq(_follower.current, 1, "and moves nothing")
	_hit(&"clap", [4, 12])
	_song.tempo = 124.0
	_changed()
	_wait(1.1)
	for frame: int in 8:
		talk.advance(30.0)
	eq(
		voice.spoken.slice(-3),
		["CLAP DONE", "BUILT", "YOURS NOW"],
		"every line of the turn, in order"
	)
	eq(voice.offers, ["TRY THESE 0/3"], "then the list of things to try")
	check(not talk.is_done(), "and that is not the end of it")
	_song.swing = 0.2
	_changed()
	for frame: int in 3:
		talk.advance(30.0)
	eq(voice.spoken.back(), "SWING FACT", "a thing tried: its fact")
	eq(voice.offers.back(), "TRY THESE 1/3", "and the list again, with it ticked")
	# Two in a row: the sidekick does not run behind.
	_hit(&"tom", [3])
	_follower.did("solo")
	for frame: int in 3:
		talk.advance(30.0)
	eq(voice.spoken.back(), "TOM FACT", "the tom's fact (the solo has none)")
	eq(voice.offers.back(), "TRY THESE 3/3", "all three ticked")
	eq(voice.spoken.count("SWING FACT"), 1, "nothing said twice")
	talk.close()
	voice.free()


func test_the_steps_tick_in_order_and_the_recipe_ends() -> void:
	_begin()
	eq(_follower.current, KICK, "the first step is on the table")
	_hit(&"kick", [0, 4, 8])
	near(_follower.progress(KICK), 0.75, 0.001, "three kicks: three quarters of the way")
	eq(_heard, [], "and nothing has happened yet")
	_hit(&"kick", [12])
	eq(_heard, ["landed kick NAILED"], "the fourth: done, just as asked")
	eq(_follower.current, CLAP, "and the next step comes up")
	_hit(&"clap", [4, 12])
	eq(_heard.back(), "landed clap NAILED", "the claps")
	eq(_follower.current, SWING, "a taste step is on the table")
	_song.tempo = 124.0
	_changed()
	eq(_heard.back(), "landed tempo ALREADY", "the tempo, ahead of its turn")
	check(not _follower.is_over(), "the taste step is still the player's")
	check(_follower.agree(), "they say it is good as it is")
	eq(_heard.slice(-2), ["landed swing SAID_SO", "finished"], "and that was the last: the end")
	check(_follower.is_over(), "over")
	eq(_follower.current, -1, "nothing on the table")
	eq(_follower.count(GuideFollower.Mark.DONE), 4, "all four done")


func test_another_way_there_counts_and_is_noticed() -> void:
	_begin()
	_hit(&"kick", [0, 4, 8, 14])
	_hit(&"kick", [12])
	eq(_heard, ["landed kick OWN_WAY"], "four on the floor and a fifth kick: their own way")
	# A snare where a clap was asked for is what was asked: either will do.
	_hit(&"snare", [4, 12])
	eq(_heard.back(), "landed clap NAILED", "a snare on two and four")
	# At another instrument than the step's.
	_begin()
	_follower.at_gear = "pot"
	_hit(&"kick", [0, 4, 8, 12])
	eq(_heard, ["landed kick OWN_WAY"], "the same kicks from the Bop Pot: their own way")
	_follower.at_gear = "drums"
	_hit(&"clap", [4, 12])
	eq(_heard.back(), "landed clap NAILED", "at the drum machine: as asked")
	# Several at once.
	_begin()
	for step: int in [0, 4, 8, 12]:
		_song.track(&"kick").put(Note.new(step))
	for step: int in [4, 12]:
		_song.track(&"clap").put(Note.new(step))
	_changed()
	eq(_heard, ["landed kick NAILED clap ALREADY"], "a whole beat in one go: both at once")


func test_done_stays_done() -> void:
	_begin()
	_hit(&"kick", [0, 4, 8, 12])
	_song.track(&"kick").remove(12)
	_changed()
	eq(_follower.marks[KICK], GuideFollower.Mark.DONE, "a kick taken away again un-ticks nothing")
	eq(_follower.current, CLAP, "the next step stays on the table")
	eq(_heard, ["landed kick NAILED"], "and nothing is said about it")
	eq(_follower.progress(KICK), 1.0, "it reads as done")


func test_the_users_own_drift_three_kicks_and_then_a_snare() -> void:
	_begin()
	_hit(&"kick", [0, 4, 8])
	_hit(&"snare", [4])
	eq(_heard, [], "one snare with a kick missing: not a word yet")
	_hit(&"snare", [12])
	eq(
		_heard,
		["landed clap ALREADY", "drifted kick"],
		"a second: they are making their own thing (and the backbeat is theirs already)"
	)
	eq(_follower.marks[KICK], GuideFollower.Mark.ASIDE, "the kicks are put aside, not failed")
	eq(_follower.current, SWING, "and the next open step is offered")
	eq(_follower.drifts, 1, "one drift")
	# Still watched: the fourth kick, later, is enjoyed.
	_hit(&"kick", [12])
	eq(_heard.back(), "landed kick CAME_ROUND", "four on the floor after all")
	_follower.agree()
	_song.tempo = 122.0
	_changed()
	eq(_heard.back(), "finished", "it ends like any other")


func test_one_stray_tap_is_not_drifting_and_a_knob_is_one_gesture() -> void:
	_begin()
	_hit(&"kick", [0, 4, 8])
	_hit(&"snare", [7])
	_hit(&"kick", [12])
	eq(_heard, ["landed kick NAILED"], "a stray snare, then the last kick: just as asked")
	# A wrong pad on the step's own row is the player on the step.
	_begin()
	_hit(&"kick", [0, 3])
	_song.track(&"kick").remove(3)
	_changed()
	_hit(&"kick", [5])
	eq(_heard, [], "fumbling on the kick row is not drifting")
	# A knob dragged elsewhere is one gesture however long it takes.
	for turn: int in 8:
		_song.track(&"bass").params["cutoff"] = 400.0 + turn * 50.0
		_changed(0.05)
	eq(_heard, [], "one long turn of a knob: one stray")
	_wait(1.0)
	_song.track(&"bass").params["cutoff"] = 2000.0
	_changed()
	eq(_heard, ["drifted kick"], "a second turn, later: now they have gone their own way")
	# Nothing counts while a step has only just come up.
	_begin(0.2)
	_hit(&"kick", [0])
	_hit(&"snare", [1, 2, 3])
	eq(_heard, [], "the first second and a half are grace")


func test_a_step_not_begun_takes_longer_and_doing_a_later_one_first_is_fine() -> void:
	_begin()
	_hit(&"clap", [4])
	_hit(&"clap", [12])
	eq(_heard, ["landed clap ALREADY"], "the claps before the kicks: ahead, not adrift")
	eq(_follower.current, KICK, "the kicks are still on the table")
	for step: int in [1, 2, 3]:
		_hit(&"tom", [step])
	eq(_heard.size(), 1, "three toms nobody asked for: not yet")
	_hit(&"tom", [5])
	eq(_heard.back(), "drifted kick", "a fourth: their own thing")


func test_a_taste_step_settles_or_is_left() -> void:
	_begin()
	_hit(&"kick", [0, 4, 8, 12])
	_hit(&"clap", [4, 12])
	_wait(2.0)
	_song.swing = 0.2
	_changed()
	near(_follower.progress(SWING), 0.5, 0.001, "tried: half way")
	_wait(GuideFollower.TASTE_SETTLE - 1.0)
	_song.swing = 0.3
	_changed()
	_wait(GuideFollower.TASTE_SETTLE - 0.5)
	eq(_follower.current, SWING, "still turning it: not done")
	_wait(1.0)
	eq(_heard.back(), "landed swing TASTE", "left alone a moment: it is how they like it")
	# Left for other things: kept as it is.
	_begin()
	_hit(&"kick", [0, 4, 8, 12])
	_hit(&"clap", [4, 12])
	_wait(2.0)
	_hit(&"tom", [3])
	_hit(&"tom", [7])
	eq(_heard.back(), "landed swing SAID_SO", "two things done elsewhere: the swing stays as it is")
	check(not _follower.agree(), "the step on the table now is not one to agree to")


func test_a_long_silence_is_noticed_once() -> void:
	_begin()
	_wait(GuideFollower.NUDGE_AFTER - 3.0)
	eq(_heard, [], "not yet")
	_wait(2.0)
	eq(_heard, ["stuck kick"], "after a long while with nothing done")
	_wait(GuideFollower.NUDGE_AFTER * 2.0)
	eq(_heard, ["stuck kick"], "once is enough")


func test_a_new_song_starts_the_recipe_over_and_what_is_there_already_counts() -> void:
	_begin()
	_hit(&"kick", [0, 4, 8, 12])
	_song = Song.new()
	_song.tempo = 100.0
	_changed()
	eq(_heard.back(), "started over", "another song altogether")
	eq(_follower.marks[KICK], GuideFollower.Mark.OPEN, "everything is open again")
	# A recipe started on a song that has the kicks already.
	var made: Song = Song.new()
	made.tempo = 100.0
	for step: int in [0, 4, 8, 12]:
		made.track(&"kick").put(Note.new(step))
	_song = made
	_heard.clear()
	_changed()
	eq(_heard, ["started over", "landed kick ALREADY"], "what was there is ticked, without praise")


func test_what_the_sidekick_says() -> void:
	_begin()
	var voice: Recorder = Recorder.new()
	var talk: GuideTalk = GuideTalk.new(_follower.guide, _follower, voice)
	talk.open(false)
	talk.advance(0.1)
	eq(voice.spoken, ["HELLO"], "hello first")
	eq(voice.briefs, [], "and the first step waits for it to be read")
	check(talk.skip(), "read on")
	talk.advance(0.1)
	eq(voice.briefs, ["kick"], "then the first step")
	check(not talk.skip(), "nothing to read on from")
	_hit(&"kick", [0, 4, 8, 12])
	talk.advance(0.1)
	eq(voice.spoken.back(), "KICK NAILED", "the step's own praise")
	eq(voice.moods.back(), GuideVoice.PRAISE, "said as praise")
	talk.advance(30.0)
	talk.advance(0.1)
	eq(voice.briefs.back(), "clap", "and then the next step")
	_hit(&"clap", [4, 12])
	talk.advance(0.1)
	check(voice.spoken.back() in GuideLines.DEFAULTS["nailed"], "no line of its own: a usual one")
	_follower.agree()
	_song.tempo = 124.0
	_changed()
	for frame: int in 8:
		talk.advance(30.0)
	eq(voice.spoken.back(), "DONE", "the recipe's last word")
	check(talk.is_done(), "and that is all")
	eq(talk.said.size(), voice.spoken.size(), "everything said is kept")
	talk.close()
	eq(voice.closed, 1, "put away")
	voice.free()


func test_the_sidekick_on_drifting_says_it_once_and_goes_along() -> void:
	_begin()
	var voice: Recorder = Recorder.new()
	var talk: GuideTalk = GuideTalk.new(_follower.guide, _follower, voice)
	talk.open(false)
	for frame: int in 4:
		talk.advance(30.0)
	_hit(&"kick", [0, 4, 8])
	_hit(&"snare", [4, 12])
	for frame: int in 6:
		talk.advance(2.0)
	var drifted: String = GuideLines.DEFAULTS["drifted"][0]
	eq(voice.spoken.back(), drifted, "said, in the usual words")
	eq(voice.moods.back(), GuideVoice.DRIFT, "not as praise")
	for line: GuideTalk.Line in talk.said:
		check(line.kind != "already", "the backbeat is not praised over the top of it")
	eq(voice.briefs.back(), "swing", "then it offers the next idea")
	_hit(&"kick", [12])
	for frame: int in 4:
		talk.advance(1.0)
	check(voice.spoken.back().contains("Kicks"), "the kicks coming true after all are enjoyed")
	# A second drift soon after is not remarked on.
	_follower.agree()
	for frame: int in 3:
		talk.advance(3.0)
	var before: int = voice.spoken.size()
	for knob: int in 4:
		_wait(2.0)
		_song.track(&"bass").params["cutoff"] = 500.0 + knob * 100.0
		_changed()
	eq(_heard.back(), "finished own", "the last step put aside: the end, their way")
	for frame: int in 6:
		talk.advance(30.0)
	eq(voice.spoken.slice(before), ["DONE, YOUR WAY"], "no second remark: only the end, as theirs")
	voice.free()


func test_lines_do_not_repeat_and_blanks_are_filled() -> void:
	var guide: Guide = Guide.from_json(RECIPE, "test")
	eq(GuideLines.of(guide, "hello"), PackedStringArray(["HELLO"]), "the recipe's own line")
	eq(
		GuideLines.of(guide, "nudge"),
		PackedStringArray(GuideLines.DEFAULTS["nudge"]),
		"or the usual"
	)
	eq(GuideLines.fill("{step}: {count}", guide.steps[0], 3), "Kicks: 3", "blanks filled in")
	eq(GuideLines.read("one"), PackedStringArray(["one"]), "one line")
	eq(GuideLines.read(["a", "", "b"]), PackedStringArray(["a", "b"]), "or several")
	# A moment with several lines goes round them.
	_begin(2.0, RECIPE.replace('"hello": ["HELLO"]', '"hello": ["HELLO"], "nailed": ["A", "B"]'))
	var voice: Recorder = Recorder.new()
	var talk: GuideTalk = GuideTalk.new(_follower.guide, _follower, voice)
	talk.open(false)
	_hit(&"kick", [0, 4, 8, 12])
	for frame: int in 3:
		talk.advance(30.0)
	_hit(&"clap", [4, 12])
	for frame: int in 3:
		talk.advance(30.0)
	_follower.agree()
	_song.tempo = 124.0
	_changed()
	for frame: int in 6:
		talk.advance(30.0)
	var praise: Array[String] = []
	for line: GuideTalk.Line in talk.said:
		if line.kind == "nailed" and line.text != "KICK NAILED":
			praise.append(line.text)
	eq(praise, ["A", "B"], "two steps done, in the recipe's words: not the same twice running")
	voice.free()


# --- helpers ---


## The strict recipe's three steps done: the kicks, the claps, the tempo, and
## the turn.
func _build_strict() -> void:
	_hit(&"kick", [0, 4, 8, 12])
	_wait(GuideStep.SETTLE + 0.05)
	_hit(&"clap", [4, 12])
	_wait(GuideStep.SETTLE + 0.05)
	_song.tempo = 124.0
	_changed()
	_wait(1.1)
	eq(_heard.back(), "turned", "the loop is built")


## A fresh song and a follower of a small recipe (the loose one, unless
## another is given), looked at once, and past its first moments (`wait`
## seconds).
func _begin(wait: float = 2.0, recipe: String = RECIPE) -> void:
	_song = Song.new()
	_song.tempo = 100.0
	_follower = GuideFollower.new(Guide.from_json(recipe, "test"))
	_follower.at_gear = "drums"
	_heard = []
	var names: PackedStringArray = GuideFollower.How.keys()
	var steps: Array[GuideStep] = _follower.guide.steps
	_follower.landed.connect(
		func(landed: PackedInt32Array, how: PackedInt32Array) -> void:
			var words: PackedStringArray = PackedStringArray(["landed"])
			for index: int in landed.size():
				words.append(steps[landed[index]].id)
				words.append(names[how[index]])
			_heard.append(" ".join(words))
	)
	_follower.drifted.connect(func(step: int) -> void: _heard.append("drifted %s" % steps[step].id))
	_follower.stuck.connect(func(step: int) -> void: _heard.append("stuck %s" % steps[step].id))
	_follower.finished.connect(
		func(own: bool) -> void: _heard.append("finished own" if own else "finished")
	)
	_follower.started_over.connect(func() -> void: _heard.append("started over"))
	_follower.turned.connect(func() -> void: _heard.append("turned"))
	_follower.strayed.connect(func(step: int) -> void: _heard.append("strayed %s" % steps[step].id))
	var tries: Array[Guide.Try] = _follower.guide.tries
	_follower.tried.connect(func(index: int) -> void: _heard.append("tried %s" % tries[index].id))
	_changed(wait)


## Put hits on a drum, one at a time, a moment apart, as a hand does.
func _hit(id: StringName, steps: Array) -> void:
	for step: int in steps:
		_song.track(id).put(Note.new(step))
		_changed()


## The song changed: the follower looks, `seconds` later.
func _changed(seconds: float = 0.3) -> void:
	_revision += 1
	_follower.look(seconds, _song, false, _revision)


func _wait(seconds: float) -> void:
	_follower.look(seconds, _song, false, _revision)
