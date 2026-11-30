extends MusicCase
## What iteration 3 added to `Music`, driving the real engine: notes that are
## nudged and repeated, a track's own swing, offset and mute, solo, the fill,
## the roll and kits. It runs after `test_music.gd` (the first test there
## looks at the song the game booted into).

const SongTests: GDScript = preload("res://tests/test_song.gd")


func test_a_song_from_before_the_drums_grew_opens_and_plays() -> void:
	var path: String = SCRATCH.path_join("old-song.json")
	eq(Song.write_text(path, SongTests.OLD_SONG), OK, "an old song file is there")
	Music.set_playing(false)
	await _silence()
	_collect_warnings()
	check(Music.open_song(path), "it opens")
	_stop_collecting_warnings()
	_no_warnings("without complaint")
	eq(Music.song.tracks.size(), Music.describe()["tracks"].size(), "with every track there is")
	eq(Music.song.track_index(&"keys"), KEYS, "the keys are where the engine has them")
	eq(Music.song.tracks[KEYS].notes.size(), 3, "with their notes")
	near(Music.get_param("pan", HAT), 0.35, 0.0, "and the hat its place in the mix")
	Music.set_param("tempo", FASTEST_TEMPO)
	Music.set_playing(true)
	var used: Array[StringName] = [&"kick", &"snare", &"bass", &"keys", &"lead"]
	var peaks: Dictionary[StringName, float] = await _peaks(2.5, used)
	for id: StringName in used:
		check(peaks[id] > 0.3, "its %s is heard: %f" % [id, peaks[id]])
	for id: StringName in [&"clap", &"open_hat", &"tom", &"perc", &"cymbal", &"cymbal_b"]:
		near(peaks[id], 0.0, 0.0001, "the %s it never had plays nothing" % id)


func test_nudge_repeat_and_a_tracks_own_feel_are_heard_as_written() -> void:
	var song: Song = Song.new()
	song.tempo = FASTEST_TEMPO
	await _start(song)
	await _quiet()
	# Two ticking voices, short enough to leave silence between hits.
	for track: int in [HAT, OPEN_HAT]:
		Music.set_param("decay", 0.01, track)
	check(Music.set_param("swing", 0.75, HAT), "a track has a swing of its own")
	check(Music.set_param("offset", 0.375, OPEN_HAT), "and a place before or behind the beat")
	near(Music.song.tracks[HAT].params["swing"], 0.75, 0.0, "the song remembers it")
	Music.put_note(HAT, 0)
	Music.put_note(HAT, 1)
	var late: Note = Music.put_note(HAT, 4, Note.DRUM_PITCH, 100, 1, 100, 25)
	var twice: Note = Music.put_note(HAT, 8, Note.DRUM_PITCH, 100, 1, 100, 0, 2)
	var early: Note = Music.put_note(HAT, 12, Note.DRUM_PITCH, 100, 1, 100, -50)
	Music.put_note(OPEN_HAT, 14)
	eq(late.to_array(), [4, 60, 100, 1, 100, 25], "a nudged note is stored")
	eq(twice.to_array(), [8, 60, 100, 1, 100, 0, 2], "and a repeated one")
	eq(early.nudge, -50, "and an early one")
	eq(Music.put_note(HAT, 5, 60, 100, 1, 100, 99, 99).to_array(), [5, 60, 100, 1, 100, 50, 8])
	check(Music.remove_note(HAT, 5), "values out of range are clamped")

	# Where those fall in the bar, in steps: the hat's odd steps are a
	# quarter of a step late by its swing, and the open hat is late by its
	# offset. Then the same as gaps from each hit to the next, round the bar.
	var places: Array[float] = [0.0, 1.25, 4.25, 8.0, 8.5, 11.5, 14.375]
	var gaps: Array[float] = []
	for index: int in places.size():
		var next: float = places[(index + 1) % places.size()]
		gaps.append(fposmod(next - places[index], STEPS))
	check(await _until(_step_between.bind(10, 15)), "the loop goes round")
	check(await _until(_step_between.bind(0, 4)), "with the new notes in it")
	var heard: Array[int] = await _hits_heard(2.2)
	check(heard.size() > gaps.size() + 1, "the hits are heard: %d" % heard.size())
	var per_step: float = AudioServer.get_mix_rate() * 60.0 / FASTEST_TEMPO / Song.STEPS_PER_BEAT
	var matched: bool = false
	for start: int in gaps.size():
		var fits: bool = heard.size() > 1
		for index: int in range(1, heard.size()):
			var wanted: float = gaps[(start + index - 1) % gaps.size()] * per_step
			fits = fits and absf(heard[index] - heard[index - 1] - wanted) <= HIT_SLACK
		matched = matched or fits
	# A hundredth of a step, the least a nudge can be, is 22 frames here.
	check(matched, "every hit is where it was written: %s" % [heard])

	# Mute silences a track and is part of the song.
	Music.set_mute(HAT, true)
	check(Music.is_muted(HAT) and not Music.is_audible(HAT), "the hat is muted")
	check(Music.is_audible(OPEN_HAT), "the open hat is not")
	await wall_seconds(0.3)
	var peaks: Dictionary[StringName, float] = await _peaks(1.0, [])
	near(peaks[&"hat"], 0.0, 0.0001, "a muted track shows no level")
	check(peaks[&"open_hat"] > 0.3, "the others play on: %f" % peaks[&"open_hat"])
	near(Song.from_json(Music.song.to_json()).track(&"hat").params["mute"], 1.0, 0.0, "saved")
	Music.set_mute(HAT, false)

	# Solo silences every other track and is not.
	Music.set_solo(HAT, true)
	check(Music.is_solo(HAT) and Music.is_audible(HAT), "the hat is soloed")
	check(not Music.is_audible(OPEN_HAT), "so the open hat is not heard")
	check(not Music.is_muted(OPEN_HAT), "though it is not muted")
	await wall_seconds(0.3)
	peaks = await _peaks(1.0, [])
	check(peaks[&"hat"] > 0.3, "the soloed track plays: %f" % peaks[&"hat"])
	near(peaks[&"open_hat"], 0.0, 0.0001, "the others show no level")
	check(not Music.song.tracks[OPEN_HAT].params.has("mute"), "solo is not written into the song")
	Music.set_solo(OPEN_HAT, true)
	check(Music.is_audible(OPEN_HAT) and Music.is_audible(HAT), "two tracks can be soloed")
	Music.clear_solo()
	check(not Music.is_solo(HAT) and Music.is_audible(OPEN_HAT), "solo is taken away")
	Music.set_solo(HAT, true)
	Music.load_song(song)
	check(not Music.is_solo(HAT), "and forgotten when a song is loaded")


func test_a_held_fill_is_heard_and_is_not_part_of_the_song() -> void:
	var song: Song = Song.new()
	song.tempo = FASTEST_TEMPO
	await _start(song)
	check(not Music.filling and not Music.fill_held(), "no fill to begin with")
	Music.set_param("fill_length", 8.0)
	Music.set_fill(true)
	check(Music.fill_held(), "the fill is held")
	# Nothing is written in this song: all that is heard is the fill.
	var filled: bool = false
	var hands: bool = false
	var landed: bool = false
	var deadline: int = Time.get_ticks_msec() + 4000
	while not landed and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		filled = filled or Music.filling
		hands = hands or Music.level(&"snare") > 0.0 or Music.level(&"tom") > 0.0
		landed = hands and Music.level(&"cymbal") > 0.0
	check(filled, "the end of the bar is played as a fill")
	check(hands, "on the snare and the tom")
	check(landed, "and it lands on a cymbal")
	near(Music.level(&"hat"), 0.0, 0.0001, "nothing else joins in")
	Music.set_fill(false)
	check(not Music.fill_held(), "the fill is let go")
	check(await _until(func() -> bool: return not Music.filling), "and stops")
	check(not Music.song.params.has("fill"), "holding it is not written into the song")
	near(Music.song.params["fill_length"], 8.0, 0.0, "how long a fill is, is")
	check(Music.set_param("fill", 1.0), "it is a parameter too")
	near(Music.get_param("fill"), 1.0, 0.0, "that reads as held")
	Music.set_param("fill", 0.0)
	eq(Music.song.tracks[SNARE].notes.size(), 0, "and a fill writes no notes")


func test_a_roll_repeats_a_drum_and_is_recorded() -> void:
	var song: Song = Song.new()
	song.tempo = TEMPO
	song.tracks[HAT].params["decay"] = 0.01
	Music.recording = false
	Music.set_playing(false)
	await _silence()
	Music.load_song(song)
	await _quiet()
	var hat: Track = Music.song.tracks[HAT]
	var rates: PackedStringArray = Music.param_info("roll_rate")["choices"]
	var per_step: float = AudioServer.get_mix_rate() * 60.0 / TEMPO / Song.STEPS_PER_BEAT

	# With the loop stopped a roll begins at once and keeps the tempo.
	Music.set_param("roll_rate", rates.find("1/32"))
	_listen()
	check(Music.roll_on(HAT, 110), "a pad is held with repeat on")
	check(Music.is_rolling(HAT), "the track is rolling")
	await wall_seconds(0.6)
	check(Music.roll_off(HAT), "and let go")
	check(not Music.is_rolling(HAT), "the roll is over")
	await wall_seconds(0.3)
	var heard: Array[int] = _onsets(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	check(heard.size() >= 6, "the hat is hit again and again: %d times" % heard.size())
	for index: int in range(1, heard.size()):
		var gap: float = heard[index] - heard[index - 1]
		check(absf(gap - per_step / 2.0) <= HIT_SLACK, "a thirty-second apart: %f" % gap)
	check(hat.is_empty(), "nothing is written when record is off")
	check(not Music.roll_on(99), "there is no track 99")

	# With the loop running and record on, what the roll plays is written.
	# Eighths are every other step.
	Music.set_param("roll_rate", rates.find("1/8"))
	Music.set_playing(true)
	Music.recording = true
	check(await _until(func() -> bool: return Music.step >= 1), "the loop runs")
	Music.roll_on(HAT, 96)
	await wall_seconds(1.3)
	Music.roll_off(HAT)
	check(hat.notes.size() >= 6, "the roll is written: %d notes" % hat.notes.size())
	for note: Note in hat.notes:
		eq(note.step % 2, 0, "an eighth is on an even step: %s" % note)
		eq([note.velocity, note.nudge, note.repeat], [96, 0, 1], "as it was played: %s" % note)

	# Triplets fall between the steps: each is written on the nearest step
	# and nudged to where it belongs.
	Music.clear_track(HAT)
	Music.set_param("roll_rate", rates.find("1/8T"))
	Music.roll_on(HAT, 96)
	await wall_seconds(1.3)
	Music.roll_off(HAT)
	check(hat.notes.size() >= 8, "the triplets are written: %d notes" % hat.notes.size())
	for note: Note in hat.notes:
		var third: float = (note.step + note.nudge / 100.0) * 3.0 / 4.0
		check(absf(third - roundf(third)) < 0.02, "on a triplet eighth: %s" % note)

	# Faster than a step, the roll is a note that repeats inside its step.
	Music.clear_track(HAT)
	Music.set_param("roll_rate", rates.find("1/64"))
	Music.roll_on(HAT, 80)
	await wall_seconds(0.7)
	Music.roll_off(HAT)
	check(hat.notes.size() >= 6, "the fast roll is written: %d notes" % hat.notes.size())
	for note: Note in hat.notes:
		eq([note.velocity, note.nudge, note.repeat], [80, 0, 4], "four to a step: %s" % note)

	# One rate does not fit a pattern of sixteenths, and says so.
	var written: int = hat.notes.size()
	Music.set_param("roll_rate", rates.find("1/16T"))
	_collect_warnings()
	Music.roll_on(HAT, 80)
	await wall_seconds(0.3)
	Music.roll_off(HAT)
	_stop_collecting_warnings()
	eq(_warnings.size(), 1, "a roll that cannot be written is reported: %s" % [_warnings])
	eq(hat.notes.size(), written, "and writes nothing")
	Music.recording = false
	Music.set_playing(false)


func test_a_kit_changes_all_the_drums_at_once() -> void:
	Music.set_playing(false)
	Music.load_song(Song.new())
	eq(Music.song.kit, "", "a new song names no kit")
	var dusty: Kit = Kit.find("Dusty")
	check(dusty != null, "the dusty kit is there")
	if dusty == null:
		return
	_collect_warnings()
	check(Music.apply_kit(dusty), "it is put on the drums")
	_no_warnings("without complaint")
	eq(Music.song.kit, "Dusty", "the song says which kit it has")
	for index: int in Music.song.set_tracks(0):
		var track: Track = Music.song.tracks[index]
		if not track.is_drum():
			eq(track.patch, "", "the %s is left alone" % track.id)
			check(track.params.is_empty(), "and so is its sound")
			continue
		eq(track.patch, dusty.patches[track.id], "the %s has the kit's patch" % track.id)
		var patch: Patch = Patch.find(track.kind, track.patch)
		for param: String in patch.params:
			near(Music.get_param(param, index), patch.params[param], 0.0001, "%s" % param)
	var reopened: Song = Song.from_json(Music.song.to_json())
	eq(reopened.kit, "Dusty", "the kit's name is saved with the song")
	Music.note_on(Music.song.track_index(&"clap"), Note.DRUM_PITCH)
	check(await _until(func() -> bool: return Music.level(&"clap") > 0.0), "and it is heard")

	# The punchy kit is what the engine starts with.
	check(Music.apply_kit(Kit.find("Punchy")), "another kit replaces it")
	for index: int in Music.song.drum_tracks():
		for info: Dictionary in Music.describe()["tracks"][index]["params"]:
			var param: String = info["name"]
			near(Music.get_param(param, index), info["default"], 0.0001, "%s is back" % param)

	# The brush kit, with the ride that was made again: it loads whole, its
	# ride pings and is heard.
	var brushes: Kit = Kit.find("Brushes")
	check(brushes != null and Music.apply_kit(brushes), "the brush kit is put on the drums")
	var cymbal: int = Music.song.track_index(&"cymbal")
	eq(Music.song.tracks[cymbal].patch, brushes.patches[&"cymbal"], "with its ride")
	var ride: Patch = Patch.find(&"cymbal", brushes.patches[&"cymbal"])
	for param: String in ride.params:
		near(Music.get_param(param, cymbal), ride.params[param], 0.0001, "the ride's %s" % param)
	check(Music.get_param("ping", cymbal) > 0.0, "it rings like metal")
	Music.note_on(cymbal, Note.DRUM_PITCH)
	check(await _until(func() -> bool: return Music.level(&"cymbal") > 0.0), "and it is heard")

	var broken: Kit = Kit.new()
	broken.name = "Broken"
	broken.patches = {&"kick": "No such kick", &"snare": "Rim"}
	check(not Music.apply_kit(broken), "a kit with a patch that is not there says so")
	eq(_warnings.size(), 1, "once: %s" % [_warnings])
	eq(Music.song.tracks[SNARE].patch, "Rim", "and the rest of it is applied")
	check(not Music.apply_kit(null), "no kit is no kit")
	_stop_collecting_warnings()
