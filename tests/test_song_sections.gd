extends MusicCase
## Iteration 7, package A: a song of sections, played through `Music`. Its
## sections start with their own patterns and chords on their bar lines,
## the instruments' tracks show the section heard, a track is muted on a
## bar, the filter sweeps, the song jumps, ends or goes round, an edit stays
## in its section, and the song file keeps all of it.

## One bar of each, at `TEMPO` (240): a section a second.
const SECTIONS: Array[String] = ["INTRO", "VERSE", "DROP"]
const PROGRESSIONS: Array[Array] = [[0], [5, 3], [4]]
const SCRATCH_FILE: String = "res://.shots/tests/song_sections/three.json"


## INTRO (one bar: the kick on the beat), VERSE (two bars of a one-bar loop:
## the snare on two and four) and DROP (one bar: the hat on every eighth),
## each with chords of its own and the keys following them.
func _three() -> Song:
	var song: Song = Song.new()
	song.name = "Three"
	song.tempo = TEMPO
	song.key = SongKey.new(0, "major")
	song.sections[0].name = SECTIONS[0]
	song.sections[0].bars = 1
	song.add_section(SECTIONS[1], 2)
	song.add_section(SECTIONS[2], 1)
	for index: int in 3:
		song.section = index
		song.progression = Progression.new(PROGRESSIONS[index])
	song.section = 0
	for step: int in [0, 4, 8, 12]:
		song.tracks[KICK].put(Note.new(step))
	song.section = 1
	for step: int in [4, 12]:
		song.tracks[1].put(Note.new(step))
	song.section = 2
	for step: int in range(0, 16, 2):
		song.tracks[HAT].put(Note.new(step))
	song.arrangement = PackedInt32Array([0, 1, 2])
	song.section = 0
	return song


## A part that plays the root on the downbeat, written into the keys of
## every section over that section's own chords.
func _follow_chords() -> void:
	var part: ChordPart = ChordPart.new()
	part.add(0, ChordPart.ROOT, 100, 4)
	for index: int in 3:
		check(Music.choose_section(index), "a section is chosen while stopped")
		Music.write_notes(KEYS, part.render(Music.song), part.steps_in(Music.song))
	Music.choose_section(0)


func _wait_for_section(index: int) -> bool:
	return await _until(func() -> bool: return Music.playing and Music.song.section == index)


func test_a_song_of_sections_is_written_and_read_back() -> void:
	var song: Song = _three()
	song.sections[1].set_muted(KICK, 1, true)
	song.sections[2].changes.append(Section.sweep("cutoff", 300.0, 18000.0, 0.0, 1.0))
	song.sections[2].changes.append(Section.set_at("level", 0.2, 0.5, KEYS))
	song.arrangement = PackedInt32Array([0, 1, 1, 2])
	check(not song.is_plain(), "a song of sections")
	var text: String = song.to_json()
	check(text.contains('"format": 2'), "is written as format 2")
	check(text.contains('"arrangement": ["INTRO", "VERSE", "VERSE", "DROP"]'), "its order by name")
	check(text.contains('"mutes": {"kick": [1]}'), "its mutes by bar")
	check(
		text.contains('{"param": "cutoff", "from": 300, "to": 18000, "bar": 0, "bars": 1}'),
		"a sweep"
	)
	check(text.contains('{"track": "keys", "param": "level", "value": 0.2, "bar": 0.5}'), "a set")
	eq(song.save_file(SCRATCH_FILE), OK, "and saved")
	var back: Song = Song.load_file(SCRATCH_FILE)
	check(back != null, "it reads back")
	eq(back.warnings, PackedStringArray(), "without a complaint")
	eq(back.sections.size(), 3, "every section")
	eq(Array(back.arrangement), [0, 1, 1, 2], "in its order")
	eq(back.sections[1].name, "VERSE", "by its name")
	eq(back.sections[1].bars, 2, "for its bars")
	check(back.sections[1].is_muted(KICK, 1), "with its mutes")
	eq(back.sections[2].changes.size(), 2, "and its changes")
	check(back.sections[2].changes[0].same_as(song.sections[2].changes[0]), "as they were")
	eq(Array(back.sections[1].progression.chords), [5, 3], "and each its own chords")
	back.section = 2
	eq(back.tracks[HAT].notes.size(), 8, "and patterns")
	back.section = 0
	eq(back.tracks[HAT].notes.size(), 0, "of its own")
	eq(back.to_json(), text, "and writes the same file again")
	eq(back.total_steps(), 96, "six bars from top to end")
	near(back.seconds(), 6.0, 0.001, "six seconds at 240")
	eq(back.locate(56), Vector3i(2, 1, 8), "step 56 is the second VERSE's ninth")
	eq(back.locate(96), Vector3i(-1, -1, -1), "and 96 is past the end")
	# A song of one loop is still written as it always was.
	var loop: Song = _beat()
	check(loop.is_plain(), "a loop is a song of one plain section")
	check(loop.to_json().contains('"format": 1'), "written as format 1")
	check(not loop.to_json().contains("sections"), "without sections")
	var lofi: Song = Song.load_file("res://songs/lofi.json")
	eq(lofi.sections.size(), 1, "an old song loads as one section")
	eq(lofi.sections[0].name, Section.DEFAULT_NAME, "called LOOP")
	eq(lofi.current().steps(), lofi.length, "as long as its loop, which goes round")
	# The renderer reads the same file.
	var notes: Array = []
	for index: int in 3:
		back.section = index
		notes.append(back.tracks[KICK].notes.size())
	eq(notes, [4, 0, 0], "the kick only in the intro")


func test_the_demo_song_of_sections_reads_without_a_word_and_writes_back_the_same() -> void:
	var path: String = "res://tests/data/song_of_sections.json"
	var demo: Song = Song.load_file(path)
	check(demo != null, "the demo reads")
	eq(demo.warnings, PackedStringArray(), "without a word")
	eq(demo.sections.size(), 6, "six sections")
	eq(demo.arrangement.size(), 8, "in eight entries")
	eq(demo.total_bars(), 48.0, "48 bars")
	var text: String = demo.to_json()
	var written: String = FileAccess.get_file_as_string(path)
	if text != written:
		Song.write_text(SCRATCH.path_join("song_sections/demo.json"), text)
	eq(text, written, "and writes back the same file")


func test_three_sections_play_through_with_their_patterns_and_chords() -> void:
	await _start(_three())
	Music.set_playing(false)
	_follow_chords()
	var heard: Array[Vector2i] = []
	var on_section: Callable = func(at_entry: int, index: int) -> void:
		heard.append(Vector2i(at_entry, index))
	Music.section_started.connect(on_section)
	Music.set_playing(true)
	for index: int in [1, 2, 0]:
		check(await _wait_for_section(index), "on to section %d" % index)
		eq(Music.section_name(), SECTIONS[index], "called %s" % SECTIONS[index])
		eq(Array(Music.song.progression.chords), PROGRESSIONS[index], "with its own chords")
		eq(Music.chord().degree, PROGRESSIONS[index][Music.chord_bar()], "and that chord is heard")
		var root: int = Music.song.tracks[KEYS].notes[0].pitch
		var expected: int = Chord.new(Music.song.key, PROGRESSIONS[index][0]).root_pitch(
			ChordPart.LOW
		)
		eq(root, expected, "the keys play its chords")
		eq(Music.section_step / Song.STEPS_PER_BAR, Music.section_bar, "its bar")
		check(Music.section_bar < Music.section_bars(), "inside it")
	Music.section_started.disconnect(on_section)
	eq(
		heard.slice(0, 3),
		[Vector2i(1, 1), Vector2i(2, 2), Vector2i(0, 0)],
		"in the arrangement's order"
	)
	# What each section's drums are heard to do.
	await _wait_for_section(0)
	var intro: Dictionary[StringName, float] = await _peaks(0.8, [])
	check(intro[&"kick"] > 0.3 and intro[&"hat"] < 0.05, "the intro: the kick, no hat %s" % intro)
	await _wait_for_section(2)
	var drop: Dictionary[StringName, float] = await _peaks(0.8, [])
	check(drop[&"hat"] > 0.3 and drop[&"kick"] < 0.05, "the drop: the hat, no kick %s" % drop)


func test_where_the_song_is_is_published() -> void:
	var song: Song = _three()
	await _start(song)
	eq(Music.song_bars(), 4, "four bars")
	near(Music.song_seconds(), 4.0, 0.001, "four seconds at 240")
	check(await _wait_for_section(1), "in the verse")
	check(await _until(func() -> bool: return Music.section_bar == 1), "its second bar")
	eq(Music.entry, 1, "the second entry")
	eq(Music.song_bar, 2, "the song's third bar")
	eq(Music.section_bars(), 2, "of two")
	eq(Music.song_place, Song.STEPS_PER_BAR + Music.section_step, "steps from the top")
	check(Music.step < Music.song.length, "the step is the section's loop's: %d" % Music.step)


func test_a_track_muted_on_a_bar_is_silent_there_and_only_there() -> void:
	var song: Song = _beat()
	song.sections[0].name = "MAIN"
	song.sections[0].bars = 3
	song.sections[0].set_muted(KICK, 1, true)
	await _start(song)
	# (From a beat into each bar: a report is a mix block long, and the one
	# that crosses the bar line has the kick before it ringing in it.)
	var levels: Array[float] = [0.0, 0.0, 0.0]
	var deadline: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if Music.playing and Music.section_step % Song.STEPS_PER_BAR >= Song.STEPS_PER_BEAT:
			var bar: int = Music.section_bar
			levels[bar] = maxf(levels[bar], Music.level(&"kick"))
	check(levels[0] > 0.3 and levels[2] > 0.3, "the kick plays on bars 0 and 2: %s" % [levels])
	check(levels[1] < 0.05, "and not on bar 1: %s" % [levels])
	# Set while it plays, through `Music`.
	Music.set_bar_mute(0, KICK, 1, false)
	Music.set_bar_mute(0, KICK, 2, true)
	check(await _until(func() -> bool: return Music.section_bar == 1), "round again")
	var on_one: float = 0.0
	while Music.section_bar == 1:
		if Music.section_step % Song.STEPS_PER_BAR >= Song.STEPS_PER_BEAT:
			on_one = maxf(on_one, Music.level(&"kick"))
		await get_tree().process_frame
	check(on_one > 0.3, "the mute moved off bar 1")


func test_a_sweep_opens_the_filter_over_its_bars() -> void:
	var song: Song = _three()
	song.sections[1].changes.append(Section.sweep("cutoff", 150.0, 18000.0, 0.0, 2.0))
	await _start(song)
	check(await _wait_for_section(1), "in the verse")
	# (A few steps in: it glides there from the open filter over 10 ms, and a
	# report is a mix block long.)
	check(await _until(func() -> bool: return Music.section_step >= 2), "a little way in")
	var early: float = Music.filter_open
	check(
		await _until(func() -> bool: return Music.section_bar == 1 and Music.section_step > 24),
		"late in it"
	)
	var late: float = Music.filter_open
	check(early < 0.35, "it starts closed: %s" % early)
	check(late > early + 0.3, "and opens: %s to %s" % [early, late])
	check(await _wait_for_section(2), "the next section")
	await wall_seconds(0.2)
	check(Music.filter_open > 0.95, "has the song's own filter, open: %s" % Music.filter_open)
	eq(Music.get_param("cutoff"), 18000.0, "which the sweep never changed")
	# A parameter that cannot change over time is refused.
	_collect_warnings()
	check(not Music.add_change(1, Section.set_at("tempo", 90.0, 0.0)), "the tempo cannot")
	_stop_collecting_warnings()
	check(not _warnings.is_empty(), "and says so")


func test_jumping_to_a_section() -> void:
	await _start(_three())
	check(await _wait_for_section(1), "in the verse")
	Music.jump_to(2)
	check(await _wait_for_section(2), "on to the drop")
	check(Music.section_step < 4, "from its top, on the bar line: %d" % Music.section_step)
	check(await _wait_for_section(0), "and round to the intro")
	Music.jump_to(1, true)
	check(await _wait_for_section(1), "at once, to the verse")
	check(await _until(func() -> bool: return Music.section_bar == 1), "it plays its two bars")
	# Asked while stopped: where it starts.
	Music.set_playing(false)
	Music.jump_to(2)
	eq(Music.song.section, 2, "the drop is shown at once")
	Music.set_playing(true)
	eq(Music.song.section, 2, "and the song starts there")
	check(await _until(func() -> bool: return Music.level(&"hat") > 0.3), "the drop's hat is heard")
	check(await _wait_for_section(0), "then round")


func test_the_song_goes_round_or_ends() -> void:
	await _start(_three())
	check(await _wait_for_section(2), "the last entry")
	check(await _wait_for_section(0), "goes round from the top")
	check(Music.playing and not Music.ended, "playing on")
	var ends: Array[int] = [0]
	var on_end: Callable = func() -> void: ends[0] += 1
	Music.song_ended.connect(on_end)
	Music.goes_round = false
	check(await _wait_for_section(2), "the last entry again")
	check(await _until(func() -> bool: return ends[0] == 1), "and the song ends")
	check(Music.ended, "it says so")
	check(not Music.playing, "and stops, nothing having gone on to another song")
	Music.song_ended.disconnect(on_end)
	# Started again, from the top.
	Music.set_playing(true)
	check(not Music.ended, "not ended once it starts again")
	eq(Music.song.section, 0, "from the top")
	# Something that goes on to another song when one ends.
	var next: Callable = func() -> void: Music.load_song(_beat())
	Music.song_ended.connect(next)
	check(await _until(func() -> bool: return Music.song.name == "Test beat"), "the next song")
	Music.song_ended.disconnect(next)
	check(Music.playing, "playing, from its top")
	Music.goes_round = true


func test_an_edit_is_kept_in_its_section() -> void:
	await _start(_three())
	check(await _wait_for_section(1), "in the verse")
	var stored: Note = Music.put_note(CYMBAL, 8)
	check(stored != null, "a cymbal written while the verse plays")
	check(Music.song.sections[1].patterns[CYMBAL].has_note(8), "goes into the verse")
	check(await _wait_for_section(2), "on to the drop")
	check(not Music.song.tracks[CYMBAL].has_note(8), "the drop has none")
	check(await _until(func() -> bool: return Music.level(&"cymbal") < 0.01), "nor is one heard")
	check(await _wait_for_section(1), "back in the verse")
	check(Music.song.tracks[CYMBAL].has_note(8), "it is still there")
	check(await _until(func() -> bool: return Music.level(&"cymbal") > 0.3), "and heard")
	eq(Music.song.sections[0].patterns[CYMBAL].notes.size(), 0, "the intro has none either")
	# While stopped, the one chosen.
	Music.set_playing(false)
	check(Music.choose_section(0), "the intro chosen")
	Music.put_note(CYMBAL, 2)
	check(Music.song.sections[0].patterns[CYMBAL].has_note(2), "is what is edited")
	check(not Music.song.sections[1].patterns[CYMBAL].has_note(2), "not the verse")
	Music.set_playing(true)
	check(not Music.choose_section(2), "while it plays, the section heard is the one")


func test_building_a_song_of_sections_through_music() -> void:
	await _start(_beat())
	check(Music.song.is_plain(), "a loop")
	var drop: int = Music.add_section("drop", 2, 0)
	eq(drop, 1, "a copy of the loop")
	eq(Music.song.sections[drop].name, "DROP", "in capitals")
	eq(Array(Music.song.arrangement), [0, 1], "played after it")
	check(not Music.song.is_plain(), "a song of sections now")
	eq(Music.rename_section(0, "drop"), "DROP 2", "a name is a section's own")
	Music.set_section_bars(0, 1)
	check(await _wait_for_section(1), "it plays on into the new section")
	check(Music.song.tracks[KICK].has_note(0), "with the loop's kick")
	Music.set_arrangement(PackedInt32Array([1]))
	check(await _until(func() -> bool: return Music.section_bar == 1), "the drop alone")
	check(Music.remove_section(0), "the first one taken away")
	eq(Music.song.sections.size(), 1, "one left")
	eq(Music.song.section, 0, "shown")
	check(await _until(func() -> bool: return Music.level(&"kick") > 0.3), "and still playing")


func test_a_cartridge_poured_lands_in_the_section_playing() -> void:
	await _start(_three())
	# Playing for real: while it starts, a pour lands at once, in the section
	# shown.
	check(await _until(func() -> bool: return Music.section_step >= 2), "in the intro")
	var source: Song = Song.new()
	source.tempo = TEMPO
	for step: int in [2, 6, 10, 14]:
		source.tracks[OPEN_HAT].put(Note.new(step))
	var tracks: Array[int] = [OPEN_HAT]
	var id: int = Music.hand_over(source, tracks)
	check(id >= 0, "handed over")
	var landed: Array[int] = [-1]
	var on_landed: Callable = func(which: int, _bar: int) -> void: landed[0] = which
	Music.handed_over.connect(on_landed)
	check(await _until(func() -> bool: return landed[0] == id), "it lands")
	Music.handed_over.disconnect(on_landed)
	# It lands on the next bar line, where the verse starts.
	eq(Music.song.sections[1].patterns[OPEN_HAT].notes.size(), 4, "into the verse")
	eq(Music.song.sections[0].patterns[OPEN_HAT].notes.size(), 0, "not the intro")
	eq(Music.song.sections[2].patterns[OPEN_HAT].notes.size(), 0, "nor the drop")


func test_a_section_made_shorter_lets_go_of_its_mutes_past_its_end() -> void:
	await _start(_beat())
	var drop: int = Music.add_section("drop", 8, 0)
	Music.set_bar_mute(drop, KICK, 1, true)
	Music.set_bar_mute(drop, KICK, 6, true)
	Music.set_section_bars(drop, 4)
	var here: Section = Music.song.sections[drop]
	check(here.is_muted(KICK, 1), "a mute inside it stays")
	check(not here.is_muted(KICK, 6), "one past its new end goes")
	Music.set_section_bars(drop, 8)
	check(not here.is_muted(KICK, 6), "and does not come back when it grows again")
	var back: Song = Song.from_json(Music.song.to_json())
	check(back != null, "the song reads back")
	if back != null:
		check(not back.sections[drop].is_muted(KICK, 6), "with no mute past the end")
