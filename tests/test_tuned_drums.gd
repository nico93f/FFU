extends GearCase
## Iteration 16, package D, through the game: on the drum machine a hit is
## tuned on the pads (TUNE, the 5 key) and heard at its tune; two toms
## answer each other, both ringing; a ride and a crash play in one loop on
## two cymbal rows; a drum loops a length of steps of its own (LENGTH, then a
## pad of its row) and is heard running free against the bar. And what keeps
## them: a song file, a cartridge, a sound saved before the jingles.
##
## Songs are built here in code. Voices are found by what the song says its
## drum tracks are: `_t(&"tom")` is a track, `_v(&"tom")` its row.

const TUNE: int = BeatWriter.Field.TUNE
const MASTER: int = 0
## The tom's own pitch, as the engine starts it (`params.rs`), once its sweep
## has fallen.
const TOM_HZ: float = 110.0

var _drums: DrumMachine
var _capture: AudioEffectCapture


func test_a_hit_is_tuned_on_the_pads_and_heard_at_its_tune() -> void:
	await _start()
	var tom: Track = Music.song.track(&"tom")
	var id: String = _step(&"tom", 0)
	var pad: GearCell = _drums.part(id) as GearCell
	var plain: float = await _pitch_of_a_press(id)
	check(absf(plain / TOM_HZ - 1.0) < 0.03, "a plain hit is heard at the tom's own %f" % plain)
	eq(tom.note_at(0).pitch, Note.DRUM_PITCH, "it is put as tuned")

	_click("mode:%d" % TUNE)
	eq(_drums.mode, TUNE, "TUNE shows every hit's tune on the pads")
	_click(id)
	eq(tom.note_at(0).tune(), 5, "there a press steps a hit's tune: up a fourth")
	_click(id)
	eq(tom.note_at(0).tune(), 7, "then a fifth")
	_wheel(id, 5)
	eq(tom.note_at(0).tune(), 12, "the wheel a semitone a notch: an octave up")
	check(_drums.screen.says().contains("+12 UP"), "the screen says it: %s" % _drums.screen.says())
	await _frames(2)
	check(pad.look().b > 0.7, "the pad lit high up: %s" % pad.look())
	_press(id)
	_move(id, Vector2(0.0, 60.0))
	_release(id)
	check(tom.note_at(0).tune() < 12, "a drag down tunes it down: %d" % tom.note_at(0).tune())
	_wheel(id, 12 - tom.note_at(0).tune())
	eq(tom.note_at(0).to_array(), [0, 72, 100, 1], "kept as the note's pitch, the rest of it alone")

	# Stopped, a hit changed is heard at once, at its tune: down a semitone
	# and, once that has rung out, up again.
	_wheel(id, -1)
	await wall_seconds(1.0)
	_listen()
	_wheel(id, 1)
	await wall_seconds(0.5)
	var up: float = _pitch(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	check(absf(up / (TOM_HZ * 2.0) - 1.0) < 0.03, "an octave up it is heard at %f" % up)

	# The 5 key shows the tunes too, and again goes back to the hits.
	_key(KEY_5)
	eq(_drums.mode, DrumMachine.HITS, "5 again: the hits")
	_key(KEY_5)
	eq(_drums.mode, TUNE, "5: the tunes")
	_key(KEY_5)
	# Down two octaves at the most.
	_click("mode:%d" % TUNE)
	_wheel(id, -60)
	eq(tom.note_at(0).tune(), -Note.MAX_TUNE, "two octaves down at the most")


func test_two_toms_answer_each_other_and_both_ring() -> void:
	await _start()
	var tom: int = _t(&"tom")
	_click("mode:%d" % TUNE)
	# A low tom on the one, a high one answering on the and.
	_click(_step(&"tom", 0))
	_wheel(_step(&"tom", 0), -5)
	_click(_step(&"tom", 2))
	_wheel(_step(&"tom", 2), 7)
	eq(Music.song.tracks[tom].note_at(0).tune(), -5, "the low tom")
	eq(Music.song.tracks[tom].note_at(2).tune(), 7, "the high one")
	_key(KEY_SPACE)
	var both: Callable = func() -> bool: return Music.track_voices(tom) == 2
	check(await _until(both), "the low tom rings on under the high one: two voices")
	_key(KEY_SPACE)


func test_a_ride_and_a_crash_play_in_one_loop() -> void:
	await _start()
	var tracks: Array[int] = _drums.tracks()
	eq(tracks.size(), 9, "nine drums")
	eq(Music.song.tracks[_t(&"cymbal_b")].title, "CYMBAL B", "the ninth is the second cymbal")
	eq(_v(&"cymbal_b"), 8, "on the ninth row of pads, the farthest")
	for column: int in [0, 15]:
		var id: String = _step(&"cymbal_b", column)
		check(_in_picture(_drums.part(id).touch_point()), "%s is in the picture" % id)
	# A crash on the one, a ride on the eighths.
	_click(_step(&"cymbal", 0))
	for column: int in range(0, 16, 2):
		_click(_step(&"cymbal_b", column))
	eq(Music.song.tracks[_t(&"cymbal_b")].notes.size(), 8, "the ride's eight hits")
	Music.set_playing(true)
	var crash: Callable = func() -> bool: return Music.track_level(_t(&"cymbal")) > 0.05
	var ride: Callable = func() -> bool: return Music.track_level(_t(&"cymbal_b")) > 0.05
	check(await _until(crash), "the crash is heard")
	check(await _until(ride), "and the ride with it")
	var together: Callable = func() -> bool: return crash.call() and ride.call()
	check(await _until(together), "at once")
	Music.set_playing(false)
	# L plays the ninth drum, as A plays the first.
	_key(KEY_L, true)
	eq(_drums.voice, 8, "L chooses and plays the second cymbal")
	_key(KEY_L, false)


func test_a_drum_loops_three_steps_and_is_heard_running_free() -> void:
	await _start()
	var perc: int = _t(&"perc")
	_click(_step(&"perc", 0))
	_click(_step(&"kick", 0))
	Music.set_param("mute", 1.0, _t(&"kick"))
	Music.set_param("reverb", 0.0, perc)
	Music.set_param("body_decay", 0.05, perc)
	# LENGTH, then the perc's third pad: it alone loops three steps.
	_click(BarPager.LENGTH_ID)
	check(_drums.pager.sets_length, "LENGTH is lit")
	_hover(_step(&"perc", 2))
	await _frames(2)
	check(_drums.screen.says().contains("3 STEPS"), "the screen says what a pad would do")
	_click(_step(&"perc", 2))
	eq(Music.song.tracks[perc].length, 3, "the perc loops three steps")
	eq(Music.song.tracks[_t(&"kick")].length, 16, "the kick its bar")
	check(not _drums.pager.sets_length, "and LENGTH goes out")
	await _frames(2)
	var beyond: GearCell = _drums.part(_step(&"perc", 3)) as GearCell
	eq(beyond.glow(), 0.0, "its pads past its loop are dark")
	_hover("voice:%d" % _v(&"perc"))
	await _frames(2)
	check(
		_drums.screen.says().contains("its own loop: 3 steps"),
		"the screen says the drum's own loop: %s" % _drums.screen.says()
	)

	# Played: a hit every three steps, across the bar lines (a step is 125 ms
	# at 120: 375 ms between hits, where a loop that went round with the bar
	# would put one at 2000 ms, 125 ms after the one before).
	Music.set_param("tempo", 120.0)
	_listen()
	Music.set_playing(true)
	await wall_seconds(3.2)
	var frames: PackedVector2Array = _capture.get_buffer(_capture.get_frames_available())
	_stop_listening()
	Music.set_playing(false)
	var hits: Array[int] = _onsets(frames)
	check(hits.size() >= 7, "hits heard: %d" % hits.size())
	var rate: float = AudioServer.get_mix_rate()
	for index: int in range(1, hits.size()):
		var apart: float = (hits[index] - hits[index - 1]) / rate
		check(absf(apart - 0.375) < 0.03, "three steps apart all along: %f" % apart)


func test_a_song_file_and_a_cartridge_keep_the_tunes_and_the_loop() -> void:
	var song: Song = Song.new()
	song.track(&"perc").put(Note.new(0, Note.tuned(7), 110))
	song.set_track_length(song.track_index(&"perc"), 3)
	song.track(&"tom").put(Note.new(4, 30, 90))
	eq(song.track(&"tom").note_at(4).tune(), -Note.MAX_TUNE, "a tune two octaves down at most")
	var back: Song = Song.from_json(song.to_json())
	eq(back.track(&"perc").note_at(0).to_array(), [0, 67, 110, 1], "a song file keeps a hit's tune")
	eq(back.track(&"perc").length, 3, "and a drum's loop of steps")

	Music.load_song(back)
	var slot: CartridgeSlot = CartridgeSlot.new()
	var made: Cartridge = slot.capture(Cartridge.DRUMS, "Clave and congas")
	eq(made.parts[&"perc"].steps, 3, "a drum cartridge keeps the perc's own loop")
	eq(made.parts[&"perc"].notes[0].tune(), 7, "and its hit's tune")
	check(made.parts.has(&"cymbal_b"), "and holds the second cymbal")
	var read: Cartridge = Cartridge.from_json(made.to_json())
	eq(read.warnings, PackedStringArray(), "read back cleanly")
	check(read.same_as(made), "the same cartridge")
	Music.load_song(Song.new())
	check(slot.pour(read), "poured into another song")
	eq(Music.song.track(&"perc").length, 3, "the perc loops three steps again")
	eq(Music.song.track(&"perc").note_at(0).tune(), 7, "its hit tuned")
	eq(Music.song.track(&"kick").length, 16, "the rest the cartridge's bar")


func test_a_drum_sound_saved_before_has_no_jingles() -> void:
	var perc: int = Music.song.track_index(&"perc")
	for param: String in Patch.DRUMS_ADDED_LATER:
		var info: Dictionary = Music.param_info(param, perc)
		check(not info.is_empty(), "the engine has %s" % param)
		near(Patch.DRUMS_ADDED_LATER[param], info.get("default", -1.0), 0.0, "%s's default" % param)
	var path: String = "res://.shots/tests/tuned_drums/%d/old-shaker.json" % OS.get_process_id()
	var text: String = '{"name": "Old shaker", "for": "perc", "params": {"noise": 1}}'
	eq(Song.write_text(path, text), OK, "a sound saved before the jingles")
	var old: Patch = Patch.load_file(path)
	eq(old.params.get("jingle", -1.0), 0.0, "plays no jingles")
	var tambourine: Patch = Patch.find(&"perc", "Tambourine")
	check(tambourine != null and tambourine.params["jingle"] > 0.5, "the Tambourine jingles")
	for kit_name: String in ["Disco", "Soul"]:
		var kit: Kit = Kit.find(kit_name)
		check(kit != null and String(kit.patches[&"perc"]).begins_with("Tambourine"), kit_name)
	for kit: Kit in Kit.library():
		check(kit.patches.has(&"cymbal_b"), "%s has a second cymbal" % kit.name)


# --- helpers ---


## The game with an empty one-bar song that is not playing, at 120, and the
## player focused on the drum machine.
func _start() -> void:
	var song: Song = Song.new()
	song.name = "Tuned"
	song.tempo = 120.0
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	Music.armed.clear()
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	_drums = _main.drums
	_gear = _drums
	_main.focus(_drums)
	_main.rig.snap()
	await _frames(2)


func _t(id: StringName) -> int:
	return Music.song.track_index(id)


func _v(id: StringName) -> int:
	return _drums.tracks().find(_t(id))


func _step(id: StringName, column: int) -> String:
	return "step:%d:%d" % [_v(id), column]


## Presses a pad, which puts a hit and (stopped) sounds it, and returns the
## pitch heard.
func _pitch_of_a_press(id: String) -> float:
	_listen()
	_click(id)
	await wall_seconds(0.5)
	var heard: float = _pitch(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	return heard


## The pitch of the last hit heard: rising zero crossings from 0.12 s to
## 0.32 s after it starts, the first and the last placed between samples.
func _pitch(frames: PackedVector2Array) -> float:
	var hits: Array[int] = _onsets(frames)
	if hits.is_empty():
		return 0.0
	var rate: float = AudioServer.get_mix_rate()
	var from: int = hits[-1] + int(0.12 * rate)
	var to: int = mini(hits[-1] + int(0.32 * rate), frames.size() - 1)
	var places: PackedFloat32Array = PackedFloat32Array()
	for index: int in range(from, to):
		var a: float = frames[index].x
		var b: float = frames[index + 1].x
		if a <= 0.0 and b > 0.0:
			places.append(index + a / (a - b))
	if places.size() < 3:
		return 0.0
	return (places.size() - 1) * rate / (places[-1] - places[0])


## Where sound starts after 20 ms of quiet and rises to a hit.
func _onsets(frames: PackedVector2Array) -> Array[int]:
	var found: Array[int] = []
	var rate: float = AudioServer.get_mix_rate()
	var quiet_run: int = int(0.02 * rate)
	var quiet: int = quiet_run
	for index: int in frames.size():
		var loud: float = absf(frames[index].x)
		if loud < 0.003:
			quiet += 1
			continue
		if quiet >= quiet_run:
			for ahead: int in range(index, mini(index + 200, frames.size())):
				if absf(frames[ahead].x) > 0.02:
					found.append(index)
					break
		quiet = 0
	return found


func _listen() -> void:
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = 5.0
	AudioServer.add_bus_effect(MASTER, _capture)
	_capture.clear_buffer()


func _stop_listening() -> void:
	AudioServer.remove_bus_effect(MASTER, AudioServer.get_bus_effect_count(MASTER) - 1)
