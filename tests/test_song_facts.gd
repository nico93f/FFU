extends TestCase
## The facts a guided recipe asks of a song (`SongFacts`), each on songs
## built in code: when it holds, how far along it is, what counts as more
## than was asked for, and what a fact is about.


func test_every_fact_is_registered_and_described() -> void:
	var table: Dictionary[String, SongFacts.Fact] = SongFacts.table()
	check(table.size() >= 12, "a dozen facts or more")
	for fact: String in table:
		check(not table[fact].asks.is_empty(), "%s says what it asks" % fact)
		check(table[fact].check.is_valid(), "%s has a check" % fact)
	eq(
		SongFacts.progress(Song.new(), {"fact": "no_such_fact"}),
		0.0,
		"an unknown fact is never true"
	)


func test_a_fact_written_wrongly_says_what_is_wrong() -> void:
	eq(
		SongFacts.problems({"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4]}).size(),
		0,
		"fine"
	)
	check(_has(SongFacts.problems({"fact": "hits_in"}), "no fact"), "an unknown fact")
	check(
		_has(SongFacts.problems({"fact": "hits_on", "tracks": ["kick"]}), "steps"),
		"a missing argument"
	)
	var extra: Dictionary = {"fact": "playing", "loud": true}
	check(_has(SongFacts.problems(extra), "loud"), "an argument it does not take")
	var track: Dictionary = {"fact": "hits_on", "tracks": ["cowbell"], "steps": [0]}
	check(_has(SongFacts.problems(track), "cowbell"), "a track the song does not have")
	var step: Dictionary = {"fact": "hits_on", "tracks": ["kick"], "steps": [16]}
	check(_has(SongFacts.problems(step), "16"), "a step that is not a step of a bar")
	eq(SongFacts.reading_problems("sound:bass").size(), 0, "a reading that is fine")
	check(SongFacts.reading_problems("smell").size() > 0, "a reading there is none of")
	check(SongFacts.reading_problems("sound").size() > 0, "a track's reading with no track")


func test_playing_and_the_tempo() -> void:
	var song: Song = Song.new()
	check(not SongFacts.holds(song, {"fact": "playing"}), "stopped")
	check(SongFacts.holds(song, {"fact": "playing"}, true), "playing")
	song.tempo = 100.0
	var house: Dictionary = {"fact": "tempo_between", "min": 118, "max": 130}
	check(not SongFacts.holds(song, house), "100 is not house's tempo")
	song.tempo = 124.0
	check(SongFacts.holds(song, house), "124 is")
	song.tempo = 130.0
	check(SongFacts.holds(song, house), "130 still is")
	song.swing = 0.3
	var swung: Dictionary = {"fact": "param_between", "param": "swing", "min": 0.2, "max": 0.6}
	check(SongFacts.holds(song, swung), "the song's swing")
	song.track(&"bass").params["duck"] = 0.6
	var pump: Dictionary = {
		"fact": "param_between", "track": "bass", "param": "duck", "min": 0.5, "max": 1
	}
	check(SongFacts.holds(song, pump), "a track's knob")
	song.key = SongKey.new(9, "minor")
	check(SongFacts.holds(song, {"fact": "scale_is", "scales": ["minor", "dorian"]}), "minor")
	check(not SongFacts.holds(song, {"fact": "scale_is", "scales": ["major"]}), "not major")


func test_four_on_the_floor_fills_up_kick_by_kick() -> void:
	var song: Song = Song.new()
	var floor: Dictionary = {"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4, 8, 12]}
	eq(SongFacts.progress(song, floor), 0.0, "an empty song")
	_hit(song, &"kick", [0, 4, 8])
	near(SongFacts.progress(song, floor), 0.75, 0.001, "three kicks of four")
	check(not SongFacts.holds(song, floor), "is not four on the floor")
	_hit(song, &"kick", [12])
	check(SongFacts.holds(song, floor), "four are")
	eq(SongFacts.spare(song, floor), 0, "and nothing more than was asked")
	_hit(song, &"kick", [14])
	check(SongFacts.holds(song, floor), "a fifth kick takes nothing away")
	eq(SongFacts.spare(song, floor), 1, "and is one more than was asked")
	# Two bars: the second needs its kicks too.
	song.set_track_length(song.track_index(&"kick"), 32)
	near(SongFacts.progress(song, floor), 0.5, 0.001, "two bars long, only the first has its kicks")
	_hit(song, &"kick", [16, 20, 24, 28])
	check(SongFacts.holds(song, floor), "both bars")


func test_either_track_will_do_and_a_short_one_goes_round() -> void:
	var song: Song = Song.new()
	var backbeat: Dictionary = {"fact": "hits_on", "tracks": ["clap", "snare"], "steps": [4, 12]}
	_hit(song, &"clap", [4])
	_hit(song, &"snare", [12])
	check(SongFacts.holds(song, backbeat), "a clap on two and a snare on four")
	# The snare made two bars long (its second bar empty): the one-bar clap
	# goes round under it, the snare does not.
	song.set_track_length(song.track_index(&"snare"), 32)
	near(SongFacts.progress(song, backbeat), 0.75, 0.001, "bar two has only the clap")
	_hit(song, &"snare", [28])
	check(SongFacts.holds(song, backbeat), "until the snare is there too")
	# A note past a track's end is not played, and does not count.
	var short: Song = Song.new()
	_hit(short, &"hat", [2, 6, 10, 14, 18])
	var hats: Dictionary = {"fact": "hits_on", "tracks": ["hat"], "steps": [2, 6, 10, 14]}
	check(SongFacts.holds(short, hats), "one bar of off-beat hats")
	eq(SongFacts.spare(short, hats), 0, "the hit past the end is nobody's")


func test_how_long_the_loop_is_and_whether_its_bars_differ() -> void:
	var song: Song = Song.new()
	var long: Dictionary = {"fact": "loop_bars", "tracks": ["drums"], "at_least": 2}
	var varied: Dictionary = {"fact": "bars_vary", "tracks": ["drums"]}
	check(not SongFacts.holds(song, long), "nothing plays: no length to speak of")
	_hit(song, &"kick", [0, 4, 8, 12])
	_hit(song, &"clap", [4, 12])
	check(not SongFacts.holds(song, long), "one bar")
	check(not SongFacts.holds(song, varied), "and one bar cannot vary")
	for id: StringName in [&"kick", &"clap"]:
		song.set_track_length(song.track_index(id), 32)
	_hit(song, &"kick", [16, 20, 24, 28])
	_hit(song, &"clap", [20, 28])
	check(SongFacts.holds(song, long), "two bars")
	check(not SongFacts.holds(song, varied), "a copy is not a variation")
	_hit(song, &"clap", [31])
	check(SongFacts.holds(song, varied), "one more clap at the end of bar two is")
	song.track(&"clap").remove(31)
	song.track(&"clap").remove(28)
	check(SongFacts.holds(song, varied), "and so is one fewer")
	# A second bar that has almost nothing of the first is not a variation of it.
	var other: Song = Song.new()
	_hit(other, &"kick", [0, 4, 8, 12, 19])
	other.set_track_length(other.track_index(&"kick"), 32)
	check(not SongFacts.holds(other, varied), "another beat altogether is not a small change")


func test_the_chords_and_what_follows_them() -> void:
	var song: Song = Song.new()
	var chords: Dictionary = {"fact": "chords_change", "bars": 2, "different": 2}
	check(not SongFacts.holds(song, chords), "one bar of chord 1")
	song.progression = Progression.new([0, 0])
	check(not SongFacts.holds(song, chords), "two bars of the same chord")
	song.progression = Progression.new([0, 5, 3, 6])
	check(SongFacts.holds(song, chords), "four chords")
	song.key = SongKey.new(9, "minor")
	# A minor: Am F Dm G. A bass on each root, an octave apart.
	var bass: Track = song.track(&"bass")
	song.set_track_length(song.track_index(&"bass"), 64)
	var every: Dictionary = {"fact": "plays_every_bar", "tracks": ["bass"]}
	var roots: Dictionary = {"fact": "roots_under_chords", "tracks": ["bass"]}
	bass.put(Note.new(2, 33, 100, 2))
	bass.put(Note.new(18, 41, 100, 2))
	near(SongFacts.progress(song, every), 0.5, 0.001, "the bass plays in two bars of four")
	bass.put(Note.new(34, 38, 100, 2))
	bass.put(Note.new(50, 40, 100, 2))
	check(SongFacts.holds(song, every), "in all four")
	near(SongFacts.progress(song, roots), 0.75, 0.001, "an E under G is not its root")
	bass.put(Note.new(52, 43, 100, 2))
	check(SongFacts.holds(song, roots), "a G is")
	# Keys: three notes at least in every bar.
	var keys: Track = song.track(&"keys")
	song.set_track_length(song.track_index(&"keys"), 64)
	var stacked: Dictionary = {"fact": "chords_every_bar", "tracks": ["keys"], "notes": 3}
	for bar: int in 4:
		for pitch: int in [57, 60]:
			keys.put(Note.new(bar * 16, pitch, 90, 4))
	check(not SongFacts.holds(song, stacked), "two notes are not a chord")
	for bar: int in 4:
		keys.put(Note.new(bar * 16 + 6, 64, 90, 4))
	check(SongFacts.holds(song, stacked), "three in every bar are, struck together or not")


func test_how_many_notes_and_how_many_different() -> void:
	var song: Song = Song.new()
	var tune: Dictionary = {
		"fact": "notes_at_least", "tracks": ["lead"], "count": 4, "different": 2
	}
	var lead: Track = song.track(&"lead")
	for step: int in [0, 4]:
		lead.put(Note.new(step, 72))
	near(SongFacts.progress(song, tune), 0.5, 0.001, "two notes of four")
	for step: int in [8, 12]:
		lead.put(Note.new(step, 72))
	check(not SongFacts.holds(song, tune), "four of one pitch are no tune")
	lead.put(Note.new(14, 76))
	check(SongFacts.holds(song, tune), "with another pitch they are")


func test_what_a_fact_is_about_and_what_a_change_touched() -> void:
	var floor: Dictionary = {"fact": "hits_on", "tracks": ["kick"], "steps": [0]}
	check("notes:kick" in SongFacts.about(floor), "four on the floor is about the kick's notes")
	check(not "notes:snare" in SongFacts.about(floor), "not the snare's")
	var long: Dictionary = {"fact": "loop_bars", "tracks": ["drums"], "at_least": 2}
	check("length:clap" in SongFacts.about(long), "the drums are every drum")
	check(not "length:bass" in SongFacts.about(long), "and no synth")
	check("tempo" in SongFacts.about({"fact": "tempo_between", "min": 1, "max": 2}), "the tempo")
	var song: Song = Song.new()
	var before: Dictionary[String, int] = SongFacts.readings(song)
	_hit(song, &"snare", [4])
	song.tempo = 111.0
	song.track(&"bass").params["cutoff"] = 900.0
	song.track(&"keys").params["level"] = 0.1
	var touched: Array[String] = []
	var after: Dictionary[String, int] = SongFacts.readings(song)
	for reading: String in after:
		if after[reading] != before[reading]:
			touched.append(reading)
	touched.sort()
	eq(
		touched,
		["level:keys", "notes:snare", "sound:bass", "tempo"],
		"what changed, and nothing else"
	)
	eq(
		SongFacts.reading(song, "notes:snare"),
		after["notes:snare"],
		"one reading is the same number"
	)


func test_the_exact_facts_a_note_on_a_step_and_these_very_chords() -> void:
	var song: Song = Song.new()
	var fill: Dictionary = {"fact": "note_at", "tracks": ["clap"], "steps": [31]}
	eq(SongFacts.problems(fill).size(), 0, "a step of the pattern past the first bar is fine here")
	_hit(song, &"clap", [15])
	check(not SongFacts.holds(song, fill), "pad 16 of bar 1 is not pad 16 of bar 2")
	song.set_track_length(song.track_index(&"clap"), 32)
	_hit(song, &"clap", [31])
	check(SongFacts.holds(song, fill), "a clap on the last step of bar 2")
	var top: Dictionary = {"fact": "chords_are", "chords": [0, 5, 3, 6]}
	song.progression = Progression.new([0, 5, 3])
	check(not SongFacts.holds(song, top), "three of the four are not the progression")
	song.progression = Progression.new([0, 6, 5, 6])
	check(not SongFacts.holds(song, top), "nor are four others")
	song.progression = Progression.new([0, 5, 3, 6])
	check(SongFacts.holds(song, top), "exactly these")
	check("chords" in SongFacts.about(top), "and it is about the chords")
	var stab: Dictionary = {"fact": "patch_is", "track": "keys", "patch": "Deep stab"}
	check(not SongFacts.holds(song, stab), "another sound")
	song.track(&"keys").patch = "Deep stab"
	check(SongFacts.holds(song, stab), "the sound of that name")
	check("sound:keys" in SongFacts.about(stab), "about the keys' sound")


func test_the_exact_facts_this_groove_and_this_rhythm() -> void:
	var song: Song = Song.new()
	song.progression = Progression.new([0, 5, 3, 6])
	var offbeat: Dictionary = {"fact": "groove_is", "track": "bass", "groove": "OFFBEAT"}
	var bass: Track = song.track(&"bass")
	check(not SongFacts.holds(song, offbeat), "no bass at all")
	# A bass line by hand, a note in every bar: any bass is not the groove.
	for step: int in [0, 16, 32, 48]:
		bass.put(Note.new(step, 36))
	check(not SongFacts.holds(song, offbeat), "notes of one's own are not OFFBEAT")
	for groove: int in LugGrooves.NAMES.size():
		_write(song, bass, LugGrooves.write(groove, null, LugGrooves.low_for(song.key)))
		eq(
			SongFacts.holds(song, offbeat),
			groove == LugGrooves.OFFBEAT,
			"%s is OFFBEAT, or is not" % LugGrooves.NAMES[groove]
		)
	_write(song, bass, LugGrooves.write(LugGrooves.OFFBEAT, null, LugGrooves.low_for(song.key, 1)))
	check(SongFacts.holds(song, offbeat), "an octave up, OFFBEAT still")
	song.progression = Progression.new([0, 5, 3, 4])
	check(not SongFacts.holds(song, offbeat), "over other chords than it was written on: not")
	_write(song, bass, LugGrooves.write(LugGrooves.OFFBEAT, null, LugGrooves.low_for(song.key)))
	check(SongFacts.holds(song, offbeat), "written again over them: it is")
	bass.put(Note.new(5, 30))
	check(not SongFacts.holds(song, offbeat), "a note added by hand: not the groove any more")
	check(
		not SongFacts.holds(song, {"fact": "groove_is", "track": "bass", "groove": "POLKA"}),
		"a groove there is none of"
	)
	var lazy: Dictionary = {"fact": "rhythm_is", "track": "keys", "rhythm": "LAZY TWO"}
	var keys: Track = song.track(&"keys")
	check(not SongFacts.holds(song, lazy), "no keys at all")
	var style: ChordBarStyle = ChordBarStyle.new()
	for rhythm: int in ChordBarStyle.RHYTHMS.size():
		style.rhythm = rhythm
		_write(song, keys, style.to_part())
		for asked: int in ChordBarStyle.RHYTHMS.size():
			var fact: Dictionary = {
				"fact": "rhythm_is", "track": "keys", "rhythm": ChordBarStyle.RHYTHMS[asked]
			}
			eq(
				SongFacts.holds(song, fact),
				asked == rhythm,
				"%s read as %s" % [ChordBarStyle.RHYTHMS[rhythm], ChordBarStyle.RHYTHMS[asked]]
			)
	# A part with its hits where no rhythm of the Chord Bar's has them is none
	# of them (the rhythm is where the hits fall, whoever wrote them).
	var odd: ChordPart = ChordPart.new()
	odd.add(1, ChordPart.ROOT, 100, 1)
	odd.add(7, ChordPart.ROOT, 100, 1)
	_write(song, keys, odd)
	for asked: String in ChordBarStyle.RHYTHMS:
		check(
			not SongFacts.holds(song, {"fact": "rhythm_is", "track": "keys", "rhythm": asked}),
			"hits on steps 2 and 8 are not the Chord Bar's %s" % asked
		)
	# A rhythm is where the notes start, in any colour, height and strum.
	style.rhythm = ChordBarStyle.LAZY_TWO
	style.colour = Chord.FLOATY
	style.height = 0
	style.strum = 30
	_write(song, keys, style.to_part())
	check(SongFacts.holds(song, lazy), "LAZY TWO, floaty, low and strummed: LAZY TWO")


## The keys' colour is told from their notes over the song's chords
## (`ChordBarStyle.colour_heard`: for a song loaded, the Chord Bar and the
## laptop name the chords so). Since iteration 15's package B it is no
## reading of the song's: no part says it, and the guided recipes' "chord's
## colour" is the Chord Bar's COLOUR moved (a deed).
func test_the_colour_of_the_keys_is_heard_from_their_notes() -> void:
	var song: Song = Song.new()
	song.progression = Progression.new([1, 4, 0, 5])
	var keys: Track = song.track(&"keys")
	var at: int = song.track_index(&"keys")
	eq(ChordBarStyle.colour_heard(song, at), &"", "no notes, no colour")
	check(SongFacts.reading_problems("colour:keys").size() > 0, "and no reading of it")
	var style: ChordBarStyle = ChordBarStyle.new()
	for colour: StringName in Chord.COLOURS:
		for rhythm: int in [ChordBarStyle.HOLD, ChordBarStyle.STABS]:
			style.colour = colour
			style.rhythm = rhythm
			_write(song, keys, style.to_part())
			eq(ChordBarStyle.colour_heard(song, at), colour, "%s in %s" % [colour, rhythm])
	var read: ChordBarStyle = ChordBarStyle.heard(song, at, ChordBarStyle.new())
	eq(read.colour, Chord.FLOATY, "the style read back: its colour")
	eq(read.rhythm, ChordBarStyle.STABS, "its rhythm")
	song.progression = Progression.new([0, 3])
	eq(ChordBarStyle.colour_heard(song, at), &"", "over other chords than its own: none")


## Notes written over a track as an easy machine writes them: a part
## rendered over the song's chords, the track as long.
func _write(song: Song, track: Track, part: ChordPart) -> void:
	track.rewrite(part.render(song))
	track.length = part.steps_in(song)
	song.update_length()


func _hit(song: Song, id: StringName, steps: Array) -> void:
	for step: int in steps:
		song.track(id).put(Note.new(step))


func _has(problems: PackedStringArray, word: String) -> bool:
	for problem: String in problems:
		if problem.contains(word):
			return true
	return false
