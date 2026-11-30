extends TestCase
## Iteration 14, package B, as data: the lanes of knobs on the studio
## laptop's ARRANGE page (`KnobLanes`): a line drawn over bars written as a
## section's changes and read back, a bend written as sweeps along its curve
## and read back as one, a line cut back by another, what the knobs of each
## kind of track are, a factory's changes read as they play; and the song
## player taking a lane's let-go along with a knob turned
## (`SongPlayer.lanes_follow_knobs`).

## A synth's cutoff and a track's level, as the engine describes them.
const CUTOFF: Dictionary = {"name": "cutoff", "min": 30.0, "max": 18000.0, "curve": "exp"}
const LEVEL: Dictionary = {"name": "level", "min": 0.0, "max": 1.0, "curve": "lin"}
const BASS: int = 9
## Where the song has the bass's cutoff.
const OWN: float = 160.0


func test_a_line_drawn_is_one_sweep_and_lets_go_where_it_ends() -> void:
	var pieces: Array[KnobLanes.Piece] = KnobLanes.paint([], 0.0, 4.0, 200.0, 6000.0, OWN, CUTOFF)
	var changes: Array[Section.Change] = KnobLanes.write(
		[], BASS, "cutoff", pieces, OWN, 8.0, CUTOFF
	)
	eq(changes.size(), 2, "a sweep, and the knob back where the song has it")
	var sweep: Section.Change = changes[0]
	eq(
		[sweep.track, sweep.param, sweep.bar, sweep.bars, sweep.from, sweep.to],
		[BASS, "cutoff", 0.0, 4.0, 200.0, 6000.0],
		"the bass's cutoff from 200 Hz to 6 kHz over four bars"
	)
	eq([changes[1].bar, changes[1].to, changes[1].is_sweep()], [4.0, OWN, false], "let go at bar 5")
	var back: Array[KnobLanes.Piece] = KnobLanes.read(changes, BASS, "cutoff", OWN, 8.0, CUTOFF)
	eq(back.size(), 1, "read back as one line")
	eq(
		[back[0].start, back[0].end, back[0].from, back[0].to],
		[0.0, 4.0, 200.0, 6000.0],
		"the same"
	)
	near(KnobLanes.value_at(back, 6.0, OWN, CUTOFF), OWN, 0.001, "and after it the song's own")
	var whole: Array[Section.Change] = KnobLanes.write(
		[],
		BASS,
		"cutoff",
		KnobLanes.paint([], 0.0, 8.0, 200.0, 6000.0, OWN, CUTOFF),
		OWN,
		8.0,
		CUTOFF
	)
	eq(whole.size(), 1, "to the section's end it needs no letting go")


func test_a_bent_line_is_written_along_its_curve_and_read_back_as_one() -> void:
	var pieces: Array[KnobLanes.Piece] = KnobLanes.paint([], 0.0, 16.0, 100.0, 8000.0, OWN, CUTOFF)
	pieces = KnobLanes.bent(pieces, 5, KnobLanes.BEND_STEP * 3.0)
	near(pieces[0].bend, 0.75, 0.0001, "three notches of the wheel")
	var changes: Array[Section.Change] = KnobLanes.write(
		[], BASS, "cutoff", pieces, OWN, 16.0, CUTOFF
	)
	eq(changes.size(), KnobLanes.BEND_PIECES, "written as sweeps along the curve")
	check(
		changes.all(func(c: Section.Change) -> bool: return c.is_sweep() and c.bars == 4.0),
		"each four bars"
	)
	var middle: float = Param.position(CUTOFF, changes[1].to)
	check(middle < 0.5, "slow first: halfway through, under halfway up (%.3f)" % middle)
	var back: Array[KnobLanes.Piece] = KnobLanes.read(changes, BASS, "cutoff", OWN, 16.0, CUTOFF)
	eq(back.size(), 1, "read back as one line")
	near(back[0].bend, 0.75, 0.01, "bent as much")
	eq([back[0].from, back[0].to], [100.0, 8000.0], "between the same ends")
	var straight: Array[KnobLanes.Piece] = KnobLanes.bent(back, 0, -0.75)
	eq(
		KnobLanes.write([], BASS, "cutoff", straight, OWN, 16.0, CUTOFF).size(),
		1,
		"bent back, one sweep again"
	)


func test_a_line_over_another_cuts_it_back_and_a_hold_at_the_song_s_own_clears() -> void:
	var pieces: Array[KnobLanes.Piece] = KnobLanes.paint([], 0.0, 8.0, 0.2, 1.0, 0.5, LEVEL)
	pieces = KnobLanes.paint(pieces, 2.0, 4.0, 0.9, 0.9, 0.5, LEVEL)
	eq(pieces.size(), 3, "the line in two, the hold between")
	eq([pieces[0].start, pieces[0].end], [0.0, 2.0], "the first part")
	near(pieces[0].to, 0.4, 0.0001, "still on its line")
	eq([pieces[1].start, pieces[1].end, pieces[1].from, pieces[1].to], [2.0, 4.0, 0.9, 0.9], "held")
	near(pieces[2].from, 0.6, 0.0001, "and the rest of the line, on it")
	var cleared: Array[KnobLanes.Piece] = KnobLanes.paint(pieces, 2.0, 3.0, 0.5, 0.5, 0.5, LEVEL)
	eq(
		cleared.map(func(p: KnobLanes.Piece) -> Array: return [p.start, p.end]),
		[[0.0, 2.0], [3.0, 4.0], [4.0, 8.0]],
		"held at the song's own, a bar is cleared"
	)
	var changes: Array[Section.Change] = KnobLanes.write(
		[], BASS, "level", cleared, 0.5, 8.0, LEVEL
	)
	var back: Array[KnobLanes.Piece] = KnobLanes.read(changes, BASS, "level", 0.5, 8.0, LEVEL)
	eq(back.size(), 3, "written and read back the same")
	near(KnobLanes.value_at(back, 2.5, 0.5, LEVEL), 0.5, 0.0001, "the cleared bar the song's own")
	near(KnobLanes.value_at(back, 3.5, 0.5, LEVEL), 0.9, 0.0001, "then held")


func test_a_factory_s_changes_are_read_as_they_play() -> void:
	# A sweep that ends before its section does holds where it got to.
	var changes: Array[Section.Change] = [
		Section.sweep("cutoff", 600.0, 8000.0, 0.0, 4.0, BASS),
		Section.set_at("level", 0.2, 2.0, BASS),
		Section.sweep("throw", 0.0, 1.0, 0.0, 1.0),
	]
	var cutoff: Array[KnobLanes.Piece] = KnobLanes.read(changes, BASS, "cutoff", OWN, 8.0, CUTOFF)
	eq(cutoff.size(), 2, "the sweep, then held where it ended")
	eq([cutoff[1].start, cutoff[1].end, cutoff[1].to], [4.0, 8.0, 8000.0], "to the section's end")
	var rewritten: Array[Section.Change] = KnobLanes.write(
		changes, BASS, "cutoff", cutoff, OWN, 8.0, CUTOFF
	)
	eq(rewritten.size(), 3, "written back as it was: the hold needs no change of its own")
	eq(
		KnobLanes.moved(changes),
		[[BASS, "cutoff"], [BASS, "level"]],
		"the knobs it moves, the laptop's effects left to their lanes"
	)


func test_each_kind_of_track_has_its_knobs() -> void:
	var song: Song = Song.new()
	var labels: Callable = func(track: int) -> Array:
		return KnobLanes.knobs(song, track).map(func(knob: Array) -> String: return knob[0])
	var params: Callable = func(track: int) -> Array:
		return KnobLanes.knobs(song, track).map(func(knob: Array) -> String: return knob[1])
	eq(
		labels.call(song.track_index(&"bass")),
		["LEVEL", "CUTOFF", "RESO", "ECHO", "REVERB", "PAN"],
		"a synth"
	)
	eq(
		params.call(song.track_index(&"hat")),
		["level", "decay", "high_cut", "echo", "reverb", "pan"],
		"a hat: its decay, its high cut for TONE"
	)
	eq(params.call(song.track_index(&"snare"))[1], "noise_decay", "a snare's decay is its noise's")
	eq(
		labels.call(KnobLanes.MASTER),
		["ECHO REPEATS", "REVERB SIZE", "REVERB DARK", "REVERB LEVEL", "VOLUME"],
		"the master"
	)
	# Every one is a knob the engine has.
	for track: int in [KnobLanes.MASTER] + range(11):
		for param: String in params.call(track):
			check(not Music.param_info(param, track).is_empty(), "%d has %s" % [track, param])


func test_a_knob_turned_takes_the_lanes_that_let_go_of_it_along() -> void:
	var player: SongPlayer = SongPlayer.new()
	player.first_song = SongPlayer.SILENT_SONG
	player.playing = false
	add_child(player)
	await get_tree().process_frame
	var song: Song = Song.new()
	song.sections[0].name = "BUILD"
	song.sections[0].bars = 8
	var bass: int = song.track_index(&"bass")
	song.tracks[bass].params["cutoff"] = 400.0
	song.params["cutoff"] = 18000.0
	song.sections[0].changes = [
		Section.sweep("cutoff", SectionLanes.SHUT_HZ, 18000.0, 0.0, 8.0),
		Section.sweep("cutoff", 900.0, 3000.0, 0.0, 4.0, bass),
		Section.set_at("cutoff", 400.0, 4.0, bass),
		Section.set_at("level", 0.5, 2.0, bass),
	]
	player.load_song(song)
	player.set_playing(false)
	player.set_param("cutoff", 6500.0)
	eq(song.sections[0].changes[0].to, 18000.0, "off, nothing follows")
	player.set_param("cutoff", 18000.0)
	player.lanes_follow_knobs = true
	player.set_param("cutoff", 6500.0)
	eq(song.sections[0].changes[0].to, 6500.0, "on, the FILTER lane opens to the master's cutoff")
	eq(song.sections[0].changes[0].from, SectionLanes.SHUT_HZ, "from where it was shut")
	player.set_param("cutoff", 1200.0, bass)
	eq(song.sections[0].changes[2].to, 1200.0, "the bass's lane lets go where its knob is now")
	eq(
		[song.sections[0].changes[1].from, song.sections[0].changes[1].to],
		[900.0, 3000.0],
		"its line left as drawn"
	)
	player.set_param("level", 0.5, bass)
	player.set_param("level", 0.8, bass)
	eq(song.sections[0].changes[3].to, 0.5, "a first change that was the knob's value is its own")
	player.queue_free()
	await get_tree().process_frame
