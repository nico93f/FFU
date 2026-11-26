extends TestCase
## The `Music` autoload driving the real engine. The test runner is headless:
## audio is mixed for real, in real time, but silently.
##
## Songs are built here in code, on the engine's default sounds, so these
## tests do not depend on the notes or levels of the shipped templates. Those
## have tape hiss, which also keeps sounding when the loop is stopped.

const TIMEOUT_SECONDS: float = 5.0
const MASTER: int = 0
const STEPS: int = Song.STEPS_PER_BAR
## Fast, so a bar goes by in a second (or less) of test time.
const TEMPO: float = 240.0
const FASTEST_TEMPO: float = 300.0
const SCRATCH: String = "res://.shots/tests"
const KICK: int = 0
const HAT: int = 2
const BASS: int = 3
const KEYS: int = 4
const LEAD: int = 5

var _capture: AudioEffectCapture
var _warnings: Array[String] = []


## Keep this the first test here: it looks at the song the game started with,
## before any other test loads its own.
func test_the_game_boots_into_the_lofi_song() -> void:
	eq(Music.DEFAULT_SONG, "res://songs/lofi.json", "the song the game starts with")
	var shipped: Song = Song.load_file(Music.DEFAULT_SONG)
	check(shipped != null, "it exists")
	if shipped == null:
		return
	eq(Music.song.to_json(), shipped.to_json(), "it is the song that is loaded")
	check(Music.playing, "and it is playing")
	check(await _until(func() -> bool: return Music.step > 0), "the playhead moves")


func test_each_shipped_song_plays_on_the_tracks_it_uses() -> void:
	for path: String in Song.list_files(Song.TEMPLATE_DIR):
		Music.set_playing(false)
		_collect_warnings()
		check(Music.open_song(path), "%s opens" % path)
		_stop_collecting_warnings()
		_no_warnings("%s loads without complaint" % path)
		await _silence()
		# Faster than written, so that four bars do not take twelve seconds.
		Music.set_param("tempo", FASTEST_TEMPO)
		Music.set_playing(true)

		# The tracks that must be heard: those with a note that always plays.
		var sure: Array[StringName] = []
		for track: Track in Music.song.tracks:
			for note: Note in track.notes:
				if note.chance == Note.MAX_CHANCE and note.step < Music.song.length:
					sure.append(track.id)
					break
		var pattern_seconds: float = Music.song.length * 60.0 / FASTEST_TEMPO / Song.STEPS_PER_BEAT
		var peaks: Dictionary[StringName, float] = await _peaks(pattern_seconds * 1.5 + 0.5, sure)
		for track: Track in Music.song.tracks:
			var peak: float = peaks[track.id]
			if track.id in sure:
				check(peak > 0.3, "%s: %s should have shown a level: %f" % [path, track.id, peak])
				check(peak <= 1.0, "%s: %s stays in range: %f" % [path, track.id, peak])
			elif track.is_empty():
				near(peak, 0.0, 0.0001, "%s: %s plays nothing" % [path, track.id])


func test_the_loop_runs_and_reaches_the_master_bus() -> void:
	await _start(_beat())
	_listen()
	var from: int = Music.step
	var moved: Callable = func() -> bool: return posmod(Music.step - from, STEPS) >= 3
	check(await _until(moved), "the playhead should advance")
	await get_tree().create_timer(0.6).timeout
	var loudest: float = _loudest(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	check(loudest > 0.1, "the loop should be audible on the master bus: %f" % loudest)
	check(loudest <= 1.0, "and never clip: %f" % loudest)


func test_the_playhead_runs_through_every_bar() -> void:
	var song: Song = _beat()
	song.length = 2 * STEPS
	await _start(song)
	var seen: Dictionary[int, bool] = {}
	var steps: Array[int] = []
	var note_step: Callable = func(at: int) -> void: steps.append(at)
	Music.step_started.connect(note_step)
	var deadline: int = Time.get_ticks_msec() + 4000
	while (seen.size() < 2 or steps.size() < STEPS) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		seen[Music.bar] = true
		eq(Music.bar, Music.step / STEPS, "the bar goes with the step")
		check(Music.bar_phase >= 0.0 and Music.bar_phase < 1.0, "the bar phase stays in the bar")
	Music.step_started.disconnect(note_step)
	check(seen.has(0) and seen.has(1), "both bars are played: %s" % [seen.keys()])
	# Headless audio is mixed in bursts longer than a step at this tempo, so
	# some steps go by unseen. Enough of them are announced all the same.
	check(steps.size() >= STEPS, "steps are announced: %s" % [steps])
	check(steps.max() >= STEPS and steps.max() < 2 * STEPS, "up to the end of the pattern")
	check(steps.min() < STEPS / 2, "and from its start")


func test_tracks_report_levels_at_any_velocity_and_level() -> void:
	var song: Song = Song.new()
	song.tempo = TEMPO
	for step: int in [0, 4, 8, 12]:
		song.tracks[KICK].put(Note.new(step, Note.DRUM_PITCH, 127))
		# Barely touched, on a track turned most of the way down.
		song.tracks[HAT].put(Note.new(step + 2, Note.DRUM_PITCH, 30))
		song.tracks[LEAD].put(Note.new(step, 72, 64))
	song.tracks[HAT].params["level"] = 0.25
	song.tracks[LEAD].params["level"] = 0.1
	await _start(song)
	var used: Array[StringName] = [&"kick", &"hat", &"lead"]
	var peaks: Dictionary[StringName, float] = await _peaks(1.5, [])
	for track: Track in Music.song.tracks:
		var peak: float = peaks[track.id]
		if track.id in used:
			check(peak > 0.9, "%s should use the whole range: %f" % [track.id, peak])
			check(peak <= 1.0, "%s stays in range: %f" % [track.id, peak])
		else:
			near(peak, 0.0, 0.0001, "%s plays nothing" % track.id)
	near(Music.level(&"no_such_track"), 0.0, 0.0, "an unknown track reads as silent")

	# Between hits a short sound has died away again.
	var low: float = 1.0
	var deadline: int = Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		low = minf(low, Music.level(&"hat"))
	check(low < 0.2, "the hat should fall between hits: %f" % low)


func test_stopping_holds_the_playhead_and_goes_quiet() -> void:
	await _start(_beat())
	await _until(func() -> bool: return Music.step >= 2)
	Music.set_playing(false)
	check(not Music.playing, "stopped")
	# Echoes ring out for a moment after the last note.
	await get_tree().create_timer(2.5).timeout
	_listen()
	await get_tree().create_timer(0.3).timeout
	var loudest: float = _loudest(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	check(loudest < 0.01, "a stopped loop should be quiet: %f" % loudest)
	eq(Music.step, 0, "playhead rests at the start")


func test_editing_notes_reaches_the_engine() -> void:
	var song: Song = Song.new()
	song.tempo = TEMPO
	# Let go at once, so a voice count says whether a note is being held.
	song.tracks[KEYS].params["release"] = 0.01
	await _start(song)
	var chord: PackedInt32Array = Music.song.key.chord(60, SongKey.TRIAD)
	for chord_pitch: int in chord:
		var placed: Note = Music.put_note(KEYS, 0, chord_pitch, 100, 8)
		check(placed != null and placed.length == 8, "a note of the chord is placed")
	eq(Music.song.tracks[KEYS].notes_at(0).size(), 3, "the song holds the chord")

	var sounding: Callable = func() -> bool: return Music.voices(&"keys") == 3
	check(await _until(sounding), "a chord sounds as several voices")
	check(Music.pitch(&"keys") >= 0.5, "in the upper half of the keys' home register")
	check(Music.level(&"keys") > 0.0, "and it shows a level")
	check(await _until(_step_between.bind(3, 6)), "the loop moves on")
	eq(Music.voices(&"keys"), 3, "a long note is still sounding after its first step")
	check(await _until(_step_between.bind(11, 14)), "and on")
	eq(Music.voices(&"keys"), 0, "and has ended after its length")

	for chord_pitch: int in chord:
		check(Music.remove_note(KEYS, 0, chord_pitch), "a note of the chord is removed")
	check(not Music.remove_note(KEYS, 0, chord[0]), "only once")
	check(Music.song.tracks[KEYS].is_empty(), "the song is empty again")
	# The next time round, nothing plays where the chord was.
	check(await _until(_step_between.bind(0, 2)), "the loop comes round")
	check(await _until(_step_between.bind(3, 6)), "to where the chord was held")
	eq(Music.voices(&"keys"), 0, "a removed note no longer plays")

	check(Music.put_note(KEYS, Music.song.length, 60) == null, "no notes outside the pattern")
	check(Music.put_note(99, 0, 60) == null, "or on a track that is not there")
	for index: int in Song.NOTES_PER_STEP:
		check(Music.put_note(KEYS, 4, 48 + index) != null, "six notes fit on a step")
	check(Music.put_note(KEYS, 4, 90) == null, "a seventh does not")
	Music.put_note(KICK, 3)
	Music.clear_track(KEYS)
	check(Music.song.tracks[KEYS].is_empty(), "a track is cleared")
	check(Music.song.tracks[KICK].has_note(3), "and only that one")


func test_live_notes_sound_with_the_transport_stopped() -> void:
	var song: Song = Song.new()
	song.tracks[KEYS].params["release"] = 0.01
	Music.set_playing(false)
	Music.load_song(song)
	await _silence()
	_listen()

	check(Music.note_on(KEYS, 60, 110), "a key goes down")
	check(Music.note_on(KEYS, 64), "and another")
	check(await _until(func() -> bool: return Music.voices(&"keys") == 2), "both notes sound")
	check(Music.level(&"keys") > 0.3, "the track shows a level: %f" % Music.level(&"keys"))
	var wanted: float = (64.0 - Music.song.tracks[KEYS].home_pitch) / Track.HOME_SPAN
	near(Music.pitch(&"keys"), wanted, 0.0001, "the last key is reported")
	await get_tree().create_timer(0.3).timeout
	eq(Music.voices(&"keys"), 2, "held keys keep sounding")
	check(not Music.playing and Music.step == 0, "the loop is still stopped")
	check(Music.note_off(KEYS, 60), "a key comes up")
	check(await _until(func() -> bool: return Music.voices(&"keys") == 1), "its note ends")
	Music.note_off(KEYS, 64)
	check(await _until(func() -> bool: return Music.voices(&"keys") == 0), "and the other")

	check(Music.play_note(KEYS, 67, 100, 1), "a pad is tapped")
	check(await _until(func() -> bool: return Music.voices(&"keys") == 1), "it sounds")
	check(await _until(func() -> bool: return Music.voices(&"keys") == 0), "and ends by itself")

	check(Music.note_on(KICK, Note.DRUM_PITCH, 127), "a drum is hit")
	check(await _until(func() -> bool: return Music.level(&"kick") > 0.3), "and shows a level")
	check(not Music.note_on(99, 60), "there is no track 99")

	Music.note_on(BASS, 36)
	Music.note_on(LEAD, 72)
	await _until(func() -> bool: return Music.voices(&"bass") == 1 and Music.voices(&"lead") == 1)
	Music.all_notes_off()
	var quiet: Callable = func() -> bool: return Music.voices(&"bass") + Music.voices(&"lead") == 0
	check(await _until(quiet), "the panic button lets go of everything")
	var loudest: float = _loudest(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	check(loudest > 0.02, "all of it was audible on the master bus: %f" % loudest)


func test_a_note_placed_is_not_played_until_asked() -> void:
	Music.set_playing(false)
	Music.load_song(Song.new())
	await _silence()
	check(Music.put_note(LEAD, 0, 72) != null, "a note is written with the loop stopped")
	await get_tree().create_timer(0.3).timeout
	eq(Music.voices(&"lead"), 0, "writing is silent")
	Music.play_note(LEAD, 72)
	check(await _until(func() -> bool: return Music.voices(&"lead") == 1), "playing it is not")


func test_parameters_by_name_reach_the_engine() -> void:
	await _start(_beat())
	_collect_warnings()
	near(Music.filter_open, 1.0, 0.05, "the filter starts open")
	check(Music.set_param("cutoff", 60.0), "the master filter is closed")
	check(await _until(func() -> bool: return Music.filter_open < 0.05), "and the engine closes it")
	var cutoff: Dictionary = Music.param_info("cutoff")
	Music.set_param("cutoff", Param.value(cutoff, 0.5))
	var half: Callable = func() -> bool: return absf(Music.filter_open - 0.5) < 0.05
	check(await _until(half), "half way on the knob is half open")
	near(Param.position(cutoff, Music.get_param("cutoff")), 0.5, 0.0001, "and reads back")
	near(Music.song.params["cutoff"], Music.get_param("cutoff"), 0.0, "the song keeps it")

	check(Music.set_param("cutoff", 1000000.0), "a value past the range is taken")
	near(Music.get_param("cutoff"), cutoff["max"], 0.0001, "and clamped")
	Music.set_param("tempo", 1000.0)
	near(Music.song.tempo, Music.param_info("tempo")["max"], 0.0001, "tempo: upper limit")
	Music.set_param("tempo", 1.0)
	near(Music.get_param("tempo"), Music.param_info("tempo")["min"], 0.0001, "tempo: lower limit")
	Music.set_param("tempo", TEMPO)
	Music.set_param("swing", 0.4)
	near(Music.song.swing, 0.4, 0.0, "swing")
	check(not Music.song.params.has("tempo"), "tempo and swing are the song's own fields")
	Music.set_param("echo_time", 3.4)
	near(Music.get_param("echo_time"), 3.0, 0.0, "a stepped parameter is a whole number")

	_no_warnings("none of that is worth a warning")
	check(not Music.set_param("no_such_knob", 1.0), "an unknown song parameter is refused")
	check(is_nan(Music.get_param("no_such_knob")), "and reads as nothing")
	check(not Music.set_param("cutoff", 500.0, KICK), "a kick has no cutoff")
	check(is_nan(Music.get_param("cutoff", KICK)), "and it reads as nothing")
	check(not Music.set_param("level", 0.5, 99), "there is no track 99")
	eq(_warnings.size(), 3, "each is reported: %s" % [_warnings])
	check(_warnings.size() > 0 and "no_such_knob" in _warnings[0], "by name")
	check(Music.param_info("no_such_knob").is_empty(), "and has no description")

	# Turning a track all the way down silences it: the engine got the value.
	check(await _until(func() -> bool: return Music.level(&"kick") > 0.3), "the kick is heard")
	check(Music.set_param("level", 0.0, KICK), "the kick is turned down")
	near(Music.get_param("level", KICK), 0.0, 0.0, "the value reads back")
	near(Music.song.tracks[KICK].params["level"], 0.0, 0.0, "and is in the song")
	await get_tree().create_timer(0.5).timeout
	var peaks: Dictionary[StringName, float] = await _peaks(1.0, [])
	check(peaks[&"kick"] < 0.01, "the kick is gone: %f" % peaks[&"kick"])
	check(peaks[&"snare"] > 0.3, "the snare is not: %f" % peaks[&"snare"])
	near(Music.get_param("level", LEAD), Music.param_info("level", LEAD)["default"], 0.0)
	_stop_collecting_warnings()


func test_every_parameter_is_described_and_can_be_turned() -> void:
	Music.set_playing(false)
	Music.load_song(Song.new())
	var description: Dictionary = Music.describe()
	eq(description["tracks"].size(), Music.song.tracks.size(), "every track is described")
	check(Music.describe()["globals"].size() > 10, "the song has parameters")
	for info: Dictionary in Music.describe()["globals"]:
		var param: String = info["name"]
		near(Music.get_param(param), info["default"], 0.0001, "%s starts at its default" % param)
		for position: float in [0.0, 0.5, 1.0]:
			var value: float = Param.value(info, position)
			check(value >= info["min"] and value <= info["max"], "%s stays in range" % param)
			if info["curve"] != "step":
				near(Param.position(info, value), position, 0.0001, "%s knob" % param)
	Music.set_param("fx", 0.0)
	for index: int in Music.song.tracks.size():
		check(
			Music.describe()["tracks"][index]["params"].size() > 5,
			"track %d has parameters" % index
		)
		for info: Dictionary in Music.describe()["tracks"][index]["params"]:
			var param: String = info["name"]
			eq(Music.param_info(param, index), info, "%s is found by name" % param)
			var top: float = Param.value(info, 1.0)
			check(Music.set_param(param, top, index), "%s can be set" % param)
			near(Music.get_param(param, index), info["max"], 0.0001, "%s reaches its top" % param)
	check(Music.param_info("level", 99).is_empty(), "nothing for a track that is not there")


func test_holding_the_effect_is_published_for_the_world() -> void:
	await _start(_beat())
	await _until(func() -> bool: return Music.step >= 1)
	Music.set_param("fx", 1.0)
	check(await _until(func() -> bool: return Music.fx > 0.9), "effect comes on")
	near(Music.get_param("fx"), 1.0, 0.0, "it reads as a parameter")
	check(not Music.song.params.has("fx"), "but it is played, not written into the song")
	Music.set_param("fx", 0.0)
	check(await _until(func() -> bool: return Music.fx < 0.05), "effect goes off")


func test_the_pitch_of_a_track_follows_its_notes() -> void:
	Music.set_playing(false)
	Music.load_song(Song.new())
	await _silence()
	var home: int = Music.song.tracks[BASS].home_pitch
	Music.play_note(BASS, home)
	check(await _until(func() -> bool: return Music.pitch(&"bass") < 0.01), "a low note")
	near(Music.pitch(&"bass"), 0.0, 0.0001, "the bottom of the home register reads 0")
	Music.play_note(BASS, home + Track.HOME_SPAN / 2)
	check(await _until(func() -> bool: return Music.pitch(&"bass") > 0.4), "a higher note")
	near(Music.pitch(&"bass"), 0.5, 0.0001, "an octave up is half way")
	Music.play_note(BASS, 120)
	check(await _until(func() -> bool: return Music.pitch(&"bass") > 0.9), "a very high note")
	near(Music.pitch(&"bass"), 1.0, 0.0001, "reads 1 and no more")
	near(Music.pitch(&"no_such_track"), 0.5, 0.0, "an unknown track reads as the middle")


func test_a_patch_is_copied_onto_a_track() -> void:
	Music.set_playing(false)
	Music.load_song(Song.new())
	_collect_warnings()
	var library: Array[Patch] = Patch.library(Music.song.tracks[KEYS].kind)
	check(library.size() >= 2, "there are synth patches to choose from")
	for patch: Patch in library:
		Music.set_param("pan", -0.5, KEYS)
		check(Music.apply_patch(KEYS, patch), "%s is applied" % patch.name)
		eq(Music.song.tracks[KEYS].patch, patch.name, "the track is labelled with it")
		for param: String in patch.params:
			var got: float = Music.get_param(param, KEYS)
			near(got, patch.params[param], 0.0001, "%s: %s" % [patch.name, param])
		near(Music.get_param("pan", KEYS), -0.5, 0.0, "the place in the mix is left alone")
	_no_warnings("the shipped patches fit the engine")
	check(not Music.apply_patch(KICK, library[0]), "a synth patch does not fit the kick")
	eq(_warnings.size(), 1, "and that is reported")
	_stop_collecting_warnings()

	Music.set_param("decay", 0.125, HAT)
	var path: String = SCRATCH.path_join("saved-hat.json")
	var saved: Patch = Music.save_patch(HAT, "Saved hat", path)
	check(saved != null, "a track's sound is saved as a patch")
	var loaded: Patch = Patch.load_file(path)
	check(loaded != null, "and can be read back")
	if loaded == null:
		return
	eq([loaded.name, loaded.kind], ["Saved hat", Track.HAT], "with its name and kind")
	near(loaded.params["decay"], 0.125, 0.0, "the value that was set")
	var wanted: int = Music.describe()["tracks"][HAT]["params"].size() - Patch.NOT_IN_A_PATCH.size()
	eq(loaded.params.size(), wanted, "and every other parameter of the sound")
	check(not loaded.params.has("pan") and not loaded.params.has("duck"), "but not the mix")
	eq(Music.song.tracks[HAT].patch, "Saved hat", "the track is labelled with it")


func test_a_song_is_saved_and_opened() -> void:
	Music.set_playing(false)
	Music.load_song(_beat())
	Music.song.name = "Saved by a test"
	Music.set_key(9, "dorian")
	Music.set_param("swing", 0.3)
	Music.set_param("reverb_time", 3.0)
	Music.set_param("level", 0.2, KEYS)
	Music.put_note(KEYS, 5, 64, 90, 7, 60)
	var written: String = Music.song.to_json()
	var path: String = Music.save_song(SCRATCH.path_join("saved-song.json"))
	check(not path.is_empty(), "the song is saved")

	Music.load_song(Song.new())
	check(Music.song.tracks[KEYS].is_empty(), "another song is loaded")
	_collect_warnings()
	var loads: Array[int] = [0]
	var count: Callable = func() -> void: loads[0] += 1
	Music.song_loaded.connect(count)
	check(Music.open_song(path), "the saved song is opened")
	eq(loads[0], 1, "and announced")
	eq(Music.song.to_json(), written, "it is the song that was saved")
	check(Music.song.key.same_as(SongKey.new(9, "dorian")), "with its key")
	near(Music.get_param("reverb_time"), 3.0, 0.0, "its parameters")
	near(Music.get_param("level", KEYS), 0.2, 0.0, "its track parameters")
	eq(Music.song.tracks[KEYS].note_at(5, 64).to_array(), [5, 64, 90, 7, 60], "and its notes")
	_no_warnings("without complaint")

	check(not Music.open_song(SCRATCH.path_join("saved-hat.json")), "a patch is not a song")
	check(not Music.open_song(SCRATCH.path_join("no-such-song.json")), "nor is a missing file")
	eq(_warnings.size(), 2, "both are reported")
	eq(loads[0], 1, "and nothing was loaded")
	eq(Music.song.to_json(), written, "the song that was playing stays")
	Music.song_loaded.disconnect(count)
	_stop_collecting_warnings()


func test_loading_a_song_clamps_and_reports_what_the_engine_cannot_take() -> void:
	var song: Song = Song.new()
	song.tempo = 5000.0
	song.params["cutoff"] = 5.0
	song.params["no_such_knob"] = 1.0
	song.params["fx"] = 1.0
	song.tracks[KICK].params["cutoff"] = 500.0
	song.tracks[KEYS].params["level"] = 7.0
	_collect_warnings()
	Music.set_playing(false)
	Music.load_song(song)
	eq(_warnings.size(), 6, "every problem is reported: %s" % [_warnings])
	near(Music.song.tempo, Music.param_info("tempo")["max"], 0.0001, "the tempo is clamped")
	near(Music.get_param("cutoff"), Music.param_info("cutoff")["min"], 0.0001, "so is the filter")
	check(not Music.song.params.has("no_such_knob"), "an unknown parameter is dropped")
	check(not Music.song.params.has("fx"), "the held effect is not part of a song")
	check(not Music.song.tracks[KICK].params.has("cutoff"), "a kick has no cutoff")
	near(Music.get_param("level", KEYS), 1.0, 0.0001, "a track level is clamped")
	_stop_collecting_warnings()
	await get_tree().create_timer(0.2).timeout
	near(Music.fx, 0.0, 0.0001, "and the effect is not stuck on")


func test_the_pattern_length_can_change_and_repeat() -> void:
	Music.set_playing(false)
	Music.load_song(_beat())
	var kick: Track = Music.song.tracks[KICK]
	var hits: int = kick.notes.size()
	Music.set_length(2 * STEPS)
	eq(Music.song.length, 2 * STEPS, "two bars")
	eq(Music.song.bars(), 2, "counted in bars")
	eq(kick.notes.size(), hits, "a longer pattern starts with its new bars empty")
	Music.set_length(STEPS)
	Music.set_length(4 * STEPS, true)
	eq(kick.notes.size(), hits * 4, "unless it is asked to repeat")
	for bar: int in 4:
		check(kick.has_note(bar * STEPS + 4), "the kick of bar %d" % bar)
	Music.set_length(STEPS)
	eq(kick.notes.size(), hits * 4, "a shorter pattern keeps what is past its end")
	check(Music.put_note(KICK, STEPS + 1) == null, "though nothing can be written there")
	var saved: Song = Song.from_json(Music.song.to_json())
	eq(saved.tracks[KICK].notes.size(), hits, "and it is not written to a file")
	Music.set_length(1000)
	eq(Music.song.length, Song.MAX_STEPS, "the length is clamped")


func test_recording_writes_played_notes_into_the_pattern() -> void:
	var song: Song = Song.new()
	song.tempo = 120.0
	song.tracks[KEYS].params["release"] = 0.01
	await _start(song)
	var keys: Track = Music.song.tracks[KEYS]
	var kick: Track = Music.song.tracks[KICK]
	Music.play_note(KICK, Note.DRUM_PITCH)
	await get_tree().create_timer(0.3).timeout
	check(kick.is_empty(), "nothing is written unless record is on")

	Music.recording = true
	check(await _until(_step_between.bind(2, 3)), "the loop reaches the second beat")
	var pressed_on: int = Music.step
	Music.note_on(KEYS, 62, 90)
	Music.note_on(KICK, Note.DRUM_PITCH, 111)
	# Half a second is four steps at this tempo.
	await get_tree().create_timer(0.5).timeout
	check(keys.is_empty(), "a held note is not written before its key comes up")
	Music.note_off(KEYS, 62)
	check(await _until(func() -> bool: return not keys.is_empty()), "then it is")
	check(await _until(func() -> bool: return not kick.is_empty()), "and so is the drum hit")
	if keys.is_empty() or kick.is_empty():
		Music.recording = false
		return
	var held: Note = keys.notes[0]
	eq([keys.notes.size(), held.pitch, held.velocity], [1, 62, 90], "the note that was played")
	check(absi(held.step - pressed_on) <= 1, "on the step it was played: %s" % held)
	check(held.length >= 3 and held.length <= 5, "for as long as it was held: %s" % held)
	var hit: Note = kick.notes[0]
	eq([kick.notes.size(), hit.velocity], [1, 111], "the hit that was played")
	check(absi(hit.step - pressed_on) <= 1, "on the step it was played: %s" % hit)

	Music.note_on(LEAD, 72)
	await get_tree().create_timer(0.2).timeout
	Music.recording = false
	eq(Music.song.tracks[LEAD].notes.size(), 1, "turning record off writes what is still held")
	Music.note_off(LEAD, 72)

	# The pattern now plays what was recorded, with nobody touching a key.
	check(await _until(func() -> bool: return Music.step > held.step + 6), "the loop moves on")
	check(await _until(_step_between.bind(held.step + 1, held.step + 2)), "and comes round")
	eq(Music.voices(&"keys"), 1, "the recorded note plays by itself")

	Music.recording = true
	Music.set_playing(false)
	Music.note_on(HAT, Note.DRUM_PITCH)
	await get_tree().create_timer(0.2).timeout
	check(Music.song.tracks[HAT].is_empty(), "nothing is recorded while the loop is stopped")
	Music.recording = false


## A one-bar loop on the engine's default sounds: drums, a bass line and a
## lead, and nothing on the keys.
func _beat() -> Song:
	var song: Song = Song.new()
	song.name = "Test beat"
	song.tempo = TEMPO
	song.key = SongKey.new(9, "minor_pentatonic")
	for step: int in [0, 4, 8, 12]:
		song.tracks[KICK].put(Note.new(step))
		song.tracks[HAT].put(Note.new(step + 2))
	for step: int in [4, 12]:
		song.track(&"snare").put(Note.new(step))
	var bass: Dictionary[int, int] = {0: 33, 3: 33, 6: 38, 8: 33, 11: 33, 14: 40}
	for step: int in bass:
		song.tracks[BASS].put(Note.new(step, bass[step]))
	var lead: Dictionary[int, int] = {0: 64, 2: 69, 5: 67, 8: 64, 10: 72, 13: 69}
	for step: int in lead:
		song.tracks[LEAD].put(Note.new(step, lead[step]))
	return song


## Load a song and start it from the top, once the last test's sound is gone.
## The sound has to be gone before the song is loaded, not only before it
## starts: `Music` measures each track against the loudest it has been since
## the load, and the tail of the last test's song would count.
func _start(song: Song) -> void:
	Music.recording = false
	Music.set_playing(false)
	Music.set_param("fx", 0.0)
	await _silence()
	Music.load_song(song)
	Music.set_param("fx", 0.0)
	await _silence()
	Music.set_playing(true)


## Wait until nothing is sounding any more.
func _silence() -> void:
	var silent: Callable = func() -> bool:
		for track: Track in Music.song.tracks:
			if Music.voices(track.id) > 0 or Music.level(track.id) > 0.0:
				return false
		return true
	await _until(silent)


## The highest level each track shows over some seconds. Stops early once
## every track in `enough` has been heard.
func _peaks(seconds: float, enough: Array[StringName]) -> Dictionary[StringName, float]:
	var peaks: Dictionary[StringName, float] = {}
	for track: Track in Music.song.tracks:
		peaks[track.id] = 0.0
	var started: int = Time.get_ticks_msec()
	var deadline: int = started + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var heard: int = 0
		for track: Track in Music.song.tracks:
			peaks[track.id] = maxf(peaks[track.id], Music.level(track.id))
			if track.id in enough and peaks[track.id] > 0.3:
				heard += 1
		if not enough.is_empty() and heard == enough.size():
			break
	return peaks


func _step_between(first: int, last: int) -> bool:
	return Music.step >= first and Music.step <= last


func _until(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return false


func _collect_warnings() -> void:
	_warnings.clear()
	Music.warned.connect(_on_warned)


func _stop_collecting_warnings() -> void:
	Music.warned.disconnect(_on_warned)


func _on_warned(message: String) -> void:
	_warnings.append(message)


func _no_warnings(message: String) -> void:
	check(_warnings.is_empty(), "%s: %s" % [message, _warnings])


func _listen() -> void:
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = TIMEOUT_SECONDS * 2.0
	AudioServer.add_bus_effect(MASTER, _capture)


func _stop_listening() -> void:
	AudioServer.remove_bus_effect(MASTER, AudioServer.get_bus_effect_count(MASTER) - 1)


func _loudest(frames: PackedVector2Array) -> float:
	var loudest: float = 0.0
	for frame: Vector2 in frames:
		loudest = maxf(loudest, maxf(absf(frame.x), absf(frame.y)))
	return loudest
