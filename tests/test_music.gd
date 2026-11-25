extends TestCase
## The `Music` autoload driving the real engine. The test runner is headless:
## audio is mixed for real, in real time, but silently.

const TIMEOUT_SECONDS: float = 5.0
const MASTER: int = 0
const STEPS: int = Song.STEPS

var _capture: AudioEffectCapture


func test_the_loop_runs_and_reaches_the_master_bus() -> void:
	_reset()
	_listen()
	# Wherever the loop is when this starts, three steps on it has moved and
	# at least one kick has gone by.
	var from: int = Music.step
	var moved: Callable = func() -> bool: return posmod(Music.step - from, STEPS) >= 3
	check(await _until(moved), "the playhead should advance")
	await get_tree().create_timer(0.6).timeout
	var loudest: float = _loudest(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	check(loudest > 0.1, "the starter loop should be audible on the master bus: %f" % loudest)
	check(loudest <= 1.0, "and never clip: %f" % loudest)


func test_tracks_report_levels_when_they_play() -> void:
	_reset()
	var peaks: Dictionary[StringName, float] = {}
	var deadline: int = Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		for track: Track in Music.song.tracks:
			peaks[track.id] = maxf(peaks.get(track.id, 0.0), Music.level(track.id))
	for track: Track in Music.song.tracks:
		var peak: float = peaks[track.id]
		if track.steps.count(Track.EMPTY) == track.steps.size():
			near(peak, 0.0, 0.0001, "%s plays nothing in the starter loop" % track.id)
			continue
		check(peak > 0.3, "%s should have shown a level: %f" % [track.id, peak])
		check(peak <= 1.0, "%s level stays in range: %f" % [track.id, peak])


func test_stopping_holds_the_playhead_and_goes_quiet() -> void:
	_reset()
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


func test_placing_a_note_while_stopped_plays_it() -> void:
	_reset()
	Music.load_song(Song.new())
	Music.set_playing(false)
	await get_tree().create_timer(0.3).timeout
	_listen()
	Music.set_step(Music.song.track_index(&"lead"), 0, 4)
	await get_tree().create_timer(0.3).timeout
	var loudest: float = _loudest(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	check(loudest > 0.02, "the placed note should sound once: %f" % loudest)


func test_closing_the_filter_is_published_for_the_world() -> void:
	_reset()
	near(Music.filter_open, 1.0, 0.05, "starts open")
	Music.set_cutoff(0.0)
	check(await _until(func() -> bool: return Music.filter_open < 0.05), "closes")
	Music.set_cutoff(0.5)
	check(await _until(func() -> bool: return absf(Music.filter_open - 0.5) < 0.05), "half way")
	Music.set_cutoff(7.0)
	near(Music.cutoff, 1.0, 0.0001, "the knob is clamped")


func test_holding_the_effect_is_published_for_the_world() -> void:
	_reset()
	await _until(func() -> bool: return Music.step >= 1)
	Music.hold_fx(true)
	check(await _until(func() -> bool: return Music.fx > 0.9), "effect comes on")
	Music.hold_fx(false)
	check(await _until(func() -> bool: return Music.fx < 0.05), "effect goes off")


func test_tempo_is_clamped_to_the_song_range() -> void:
	_reset()
	Music.set_tempo(1000.0)
	near(Music.song.tempo, Song.MAX_TEMPO, 0.001, "upper limit")
	Music.set_tempo(1.0)
	near(Music.song.tempo, Song.MIN_TEMPO, 0.001, "lower limit")


func _reset() -> void:
	Music.load_song(Song.starter())
	Music.set_cutoff(1.0)
	Music.set_resonance(0.2)
	Music.hold_fx(false)
	Music.set_playing(false)
	Music.set_playing(true)


func _until(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return false


func _listen() -> void:
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = TIMEOUT_SECONDS
	AudioServer.add_bus_effect(MASTER, _capture)


func _stop_listening() -> void:
	AudioServer.remove_bus_effect(MASTER, AudioServer.get_bus_effect_count(MASTER) - 1)


func _loudest(frames: PackedVector2Array) -> float:
	var loudest: float = 0.0
	for frame: Vector2 in frames:
		loudest = maxf(loudest, maxf(absf(frame.x), absf(frame.y)))
	return loudest
