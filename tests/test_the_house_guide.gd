extends GuideCase
## The proof that the house recipe can be finished, and what comes after.
## The book taken from the stand and opened, then every step done exactly as
## the book asks, with real presses on the studio's real instruments, from
## the empty song to a house loop: every step lands in the recipe's order,
## by itself, with no key to go on and no "Not this step.". Then the turn,
## and part 2: each thing to try ticks for what its label says and for
## nothing else, and F4 puts the loop back as built, the bass, the keys and
## the lead plain notes that stay when the chords change (iteration 15,
## package B). The loop is written to
## `res://.shots/tests/guide/house-loop.json` for `tools/render.sh`.

const OUT: String = "res://.shots/tests/guide/house-loop.json"

## Every step that landed, in order, and how; and how often it turned.
var _landed: Array[String] = []
var _how: Array[int] = []
var _turns: Array[bool] = []


func test_the_house_recipe_by_the_book_and_then_it_is_yours() -> void:
	await _start()
	check(not _guides.is_following(), "no recipe to begin with")
	await _open_the_book("house-loop")
	var follower: GuideFollower = _guides.follower
	var talk: GuideTalk = _guides.talk
	var steps: Array[GuideStep] = _guides.guide.steps
	_landed = []
	_how = []
	_turns = []
	follower.landed.connect(
		func(landed: PackedInt32Array, how: PackedInt32Array) -> void:
			for index: int in landed.size():
				_landed.append(steps[landed[index]].id)
				_how.append(how[index])
	)
	follower.turned.connect(func() -> void: _turns.append(true))
	follower.finished.connect(func(_own: bool) -> void: _turns.append(false))
	check(_guides.guide.strict, "a recipe by the book")
	eq(follower.current, 0, "the first step is on the table")
	eq(_music.song.tempo, 100.0, "the studio's song is the empty one")

	# Part 1: by the book.
	await _build_the_house_loop()
	var order: Array[String] = []
	for step: GuideStep in steps:
		order.append(step.id)
	eq(_landed, order, "every step landed, in the recipe's order")
	for index: int in _how.size():
		eq(_how[index], GuideFollower.How.NAILED, "%s was done as asked" % _landed[index])
	eq(_turns, [true], "and the recipe turned, once: it does not end")
	check(follower.yours, "it is theirs now")
	eq(follower.current, -1, "no step on the table")
	check(not follower.is_over(), "and nothing is over")
	eq(follower.count(GuideFollower.Mark.DONE), steps.size(), "all of it done")
	check(await _said("turn"), "the sidekick says the loop is built")
	eq(_count_said("hold_on"), 0, "done as asked, nobody is told it was not the step")
	for line: GuideTalk.Line in talk.said:
		check(
			not line.kind in ["drifted", "drifted_again", "already"], "no such line: %s" % line.text
		)
	check(_count_said("nailed") > 0, "steps done are said to be done")

	# What it left: a house loop.
	var song: Song = _music.song
	check(
		SongFacts.holds(song, {"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4, 8, 12]}),
		"kicks"
	)
	eq(song.track(&"kick").length, 32, "the drums are two bars long")
	for id: StringName in [&"bass", &"keys", &"lead"]:
		check(not song.track(id).is_empty(), "the %s plays" % id)
		eq(song.track(id).length, 64, "over four bars")
	eq(
		ChordBarStyle.colour_heard(song, song.track_index(&"keys")),
		_studio.chord_bar.style.colour,
		"the keys play the four chords, in the Chord Bar's colour"
	)
	eq(song.tempo, 124.0, "at house's tempo")
	check(
		await _wait_for(func() -> bool: return Music.song.tempo == 124.0), "and it is heard at that"
	)
	eq(song.key.scale, "minor", "in a minor key")
	eq(song.progression.chords, PackedInt32Array([0, 5, 3, 6]), "four chords")
	eq(song.track(&"keys").patch, "Deep stab", "the keys stab")
	eq(LugGrooves.heard(song, song.track_index(&"bass")).x, LugGrooves.OFFBEAT, "the bass: OFFBEAT")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	eq(_music.save_song(OUT), OUT, "kept, to be rendered")
	var built: Song = song.copy()

	# Part 2: make it yours. Each thing ticks for what it says, and only it.
	var listed: Callable = func() -> bool:
		return _guides.voice.box.says().contains(SidekickVoice.YOURS_TITLE)
	check(await _wait_for(listed), "the box becomes the list of things to try")
	eq(_ticks(), 0, "none of them done yet")
	await _go(_studio.crank)
	_key(KEY_W)
	check(await _tried("crank"), "the Crank's SHAPE moved: its item")
	eq(_ticks(), 1, "and no other")
	await _go(_studio.chord_bar)
	_key(KEY_C)
	await wall_seconds(0.4)
	eq(_ticks(), 1, "another rhythm at the Chord Bar is not its colour")
	_key(KEY_W)
	check(await _tried("colour"), "W: the chord's colour")
	eq(_ticks(), 2, "and no other")
	# F4 in between, while the loop plays: the colour and the rhythm go back
	# on the next bar line, and that ticks nothing (what it writes into every
	# track is the book's doing, not the player's).
	var keys: int = song.track_index(&"keys")
	var built_colour: StringName = ChordBarStyle.colour_heard(built, keys)
	check(ChordBarStyle.colour_heard(song, keys) != built_colour, "another colour now")
	_key(KEY_F4)
	var colour_back: Callable = func() -> bool:
		return ChordBarStyle.colour_heard(song, keys) == built_colour
	check(await _wait_for(colour_back), "F4: the keys' colour is the book's again")
	check(await _wait_for(func() -> bool: return _same_notes(song, built)), "and every note")
	await wall_seconds(1.5)
	eq(_ticks(), 2, "the putting back ticked nothing")
	await _go(_studio.lug)
	_wheel("knob", 6)
	check(await _tried("bass_sound"), "the Lug's big knob: the bass's sound")
	eq(_ticks(), 3, "and no other")
	_click(GearMix.SOLO_ID)
	check(await _tried("solo"), "SOLO on the Lug")
	_click(GearMix.SOLO_ID)
	_click(GearMix.MUTE_ID)
	check(await _tried("mute"), "MUTE on the Lug")
	_click(GearMix.MUTE_ID)
	eq(_ticks(), 5, "the pair, and no other")
	await _go(_studio.laptop)
	var keys_before: String = JSON.stringify(Array(song.track(&"keys").notes.map(_fields)))
	_key(KEY_U)
	check(await _tried("progression"), "U: another progression")
	eq(_ticks(), 6, "and no other")
	eq(
		JSON.stringify(Array(song.track(&"keys").notes.map(_fields))),
		keys_before,
		"the keys stay as they were: an easy machine writes them over the new chords"
	)
	var fact: String = _guides.guide.tries[_try("progression")].fact
	check(fact.contains("press a rhythm and a groove again"), "(the try's answer)")
	check(
		await _wait_for(func() -> bool: return _said_text(fact)),
		"which the sidekick says: press a rhythm and a groove again"
	)
	await _go(_studio.drums)
	_wheel("swing", 3)
	check(await _tried("swing"), "the SWING knob")
	eq(_ticks(), 7, "and no other")
	await _pad(1, 3)
	check(await _tried("hits"), "a snare hit added")
	eq(_ticks(), 8, "all eight")
	check(follower.yours and not follower.is_over(), "and still nothing ends it")
	var over: Callable = func() -> bool:
		return _guides.voice.box.says().contains("%s   8/8" % SidekickVoice.YOURS_TITLE)
	check(await _wait_for(over), "the list says all eight are done")

	# F4: back as built, plain notes that stay when the chords change.
	check(song.progression.chords != built.progression.chords, "the loop is not the book's now")
	_key(KEY_F4)
	check(await _said("put_back"), "F4: the sidekick says it is back")
	var back: Callable = func() -> bool:
		return (
			song.progression.chords == built.progression.chords
			and _same_notes(song, built)
			and song.swing == built.swing
		)
	check(await _wait_for(back), "the song is the loop as built again: chords, notes, swing")
	eq(song.track(&"bass").patch, built.track(&"bass").patch, "and the bass's sound")
	eq(LugGrooves.heard(song, song.track_index(&"bass")).x, LugGrooves.OFFBEAT, "OFFBEAT again")
	# Plain notes: another chord in bar 1 moves nothing, and the Lug used
	# again writes over the bass on it.
	var bass: Track = song.track(&"bass")
	var first: int = bass.notes[0].pitch
	_music.set_chord(0, 3)
	await wall_seconds(0.3)
	eq(bass.notes[0].pitch, first, "a chord changed after the putting back: the bass stays")
	await _go(_studio.lug)
	_key(KEY_4)
	check(bass.notes[0].pitch != first, "OFFBEAT again at the Lug: written over the new chord")


func test_a_knob_turned_twenty_times_at_the_lug_moves_no_step() -> void:
	await _start()
	check(_guides.start("house-loop"), "started")
	var follower: GuideFollower = _guides.follower
	await _go(_studio.lug)
	# Past the moment after a step comes up in which nothing is remarked on.
	await wall_seconds(GuideFollower.DRIFT_GRACE + 0.3)
	for turn: int in 20:
		_wheel("knob", 1 if turn % 2 == 0 else -1)
		await wall_seconds(0.2)
	await wall_seconds(1.0)
	eq(follower.current, 0, "the first step is still on the table")
	eq(follower.count(GuideFollower.Mark.OPEN), _guides.guide.steps.size(), "every step is open")
	eq(follower.count(GuideFollower.Mark.ASIDE), 0, "none put aside")
	check(await _said("hold_on"), "it is said that this is not the step")
	await wall_seconds(1.0)
	eq(_count_said("hold_on"), 1, "once")
	for line: GuideTalk.Line in _guides.talk.said:
		check(line.kind in ["hello", "hold_on"], "and nothing else is said: %s" % line.text)
	# The grooves tried one after another, as the user did: the step waits for
	# the one the book asks for, whenever it comes.
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_2, KEY_1]:
		_key(key)
		await wall_seconds(0.3)
	eq(follower.current, 0, "still the first step")
	eq(follower.marks[_guides.guide.index_of("bass")], GuideFollower.Mark.OPEN, "the bass is open")
	_key(KEY_4)
	check(await _done("bass"), "OFFBEAT: that one is the book's, done ahead of its turn")
	check(await _said("already"), "and said as already done")
	eq(follower.current, 0, "the step on the table stays where it was")


func test_the_recipe_can_be_left_and_picked_up_where_it_was() -> void:
	await _start()
	check(_guides.start("house-loop"), "started")
	await _go(_studio.drums)
	_key(KEY_SPACE)
	check(await _done("play"), "one step done")
	for pad: int in [0, 4]:
		await _pad(0, pad)
	_key(KEY_F3)
	await _frames(2)
	check(not _guides.is_following(), "F3: put away")
	check(not _guides.voice.box.is_open(), "and the box goes")
	# Things done meanwhile count when it is picked up.
	for pad: int in [8, 12]:
		await _pad(0, pad)
	_key(KEY_F3)
	await _frames(3)
	check(_guides.is_following(), "F3 again: picked up")
	eq(_guides.guide.id, "house-loop", "the same recipe")
	eq(_guides.talk.said.back().kind, "back", "said so")
	check(await _done("kick"), "what was done while it was away is seen")
	eq(_guides.follower.marks[0], GuideFollower.Mark.DONE, "and what was done before is kept")
	# The red button on the laptop, twice: a new song, and the recipe from the top.
	await _go(_studio.laptop)
	_click("wipe")
	_click("wipe")
	var kick: int = _guides.guide.index_of("kick")
	var over: Callable = func() -> bool:
		return _guides.follower.marks[kick] == GuideFollower.Mark.OPEN
	check(await _wait_for(over), "a new, empty song starts the recipe over")
	eq(_guides.follower.current, kick, "from the kicks: the loop is still going round")
	check(_music.song.track(&"kick").is_empty(), "on an empty song")


# --- helpers ---


## A note as its fields, for comparing.
static func _fields(note: Note) -> Array[int]:
	return note.to_array()


## Whether the sidekick has said these words.
func _said_text(words: String) -> bool:
	for line: GuideTalk.Line in _guides.talk.said:
		if line.text == words:
			return true
	return false


## Whether two songs have the same notes on every track of the first set.
func _same_notes(one: Song, other: Song) -> bool:
	for index: int in one.set_tracks():
		var ours: Array[Note] = one.tracks[index].notes
		var theirs: Array[Note] = other.tracks[index].notes
		if ours.size() != theirs.size() or one.tracks[index].length != other.tracks[index].length:
			return false
		for at: int in ours.size():
			if ours[at].to_array() != theirs[at].to_array():
				return false
	return true
