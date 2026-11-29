extends TestCase
## Following a guided recipe, on songs built in code: the recipes that ship
## read clean, steps tick in order and out of it, done stays done, the
## player drifting is noticed (and one stray tap is not), taste steps, the
## nudge, a new song; and what the sidekick says about each (`GuideTalk`),
## heard through a voice that only writes it down.

## A small recipe: two structure steps at the drum machine, a taste step,
## and a structure step that is one knob.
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
	var opened: int = 0
	var closed: int = 0

	func open(_guide: Guide) -> void:
		opened += 1

	func speak(text: String, mood: StringName) -> void:
		spoken.append(text)
		moods.append(mood)

	func brief(step: GuideStep, _number: int, _total: int) -> void:
		briefs.append(step.id)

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
		for kind: String in guide.lines:
			for line: String in guide.lines[kind]:
				check(line.length() <= 130, "%s: its %s line fits two rows" % [guide.id, kind])
	for kind: String in GuideLines.KINDS:
		check(not GuideLines.of(null, kind).is_empty(), "something to say for %s" % kind)
		for line: String in GuideLines.of(null, kind):
			check(line.length() <= 130, "the usual %s line fits two rows" % kind)
	var house: Guide = Guide.find("house-loop")
	check(house.steps.size() >= 12 and house.steps.size() <= 20, "twelve to twenty steps")
	var taste: int = 0
	for step: GuideStep in house.steps:
		taste += 1 if step.is_taste() else 0
	check(taste >= 3, "a few of them the player's")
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
	check(
		drifted.begins_with("Okay, I guess you want to make your own version."), "the user's words"
	)
	eq(voice.spoken.back(), drifted, "said, warmly")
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
	# Praise goes round its lines.
	_begin()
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
	eq(praise.size(), 2, "two steps praised in the usual words")
	check(praise[0] != praise[1], "not the same words twice running")
	voice.free()


# --- helpers ---


## A fresh song and a follower of the small recipe, looked at once, and past
## its first moments (`wait` seconds).
func _begin(wait: float = 2.0) -> void:
	_song = Song.new()
	_song.tempo = 100.0
	_follower = GuideFollower.new(Guide.from_json(RECIPE, "test"))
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
