extends TestCase
## The Rust engine running inside Godot's own audio mixer. The test runner is
## headless, which means the dummy audio driver: everything is mixed for real,
## in real time, but nothing reaches the speakers.

const BUS_NAME: String = "GrooveboxTest"
const TEMPO: float = 120.0
const BEATS_TO_HEAR: int = 4
## Fast, so that a bar with a fill at its end goes by in a second.
const FILL_TEMPO: float = 240.0
const TIMEOUT_SECONDS: float = 10.0
## Frames of exact silence that must come before a sound for it to count as a
## new hit rather than the tail of the last one.
const QUIET_RUN: int = 64
const KICK: int = 0
const SNARE: int = 1
const HAT: int = 3
const OPEN_HAT: int = 4
const TOM: int = 5
const CYMBAL: int = 7
const BASS: int = 9
const KEYS: int = 10
const DRUMS: Array[String] = [
	"kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal", "cymbal_b"
]
const SYNTHS: Array[String] = ["bass", "keys", "lead"]
const PARAM_KEYS: Array[String] = [
	"name", "label", "group", "min", "max", "default", "curve", "unit", "choices"
]

var _stream: GrooveboxStream
var _player: AudioStreamPlayer
var _capture: AudioEffectCapture
## Everything captured since the stream was started, for `_hits`.
var _heard: PackedVector2Array = PackedVector2Array()


func test_parameters_reject_unknown_names_and_clamp() -> void:
	var stream: GrooveboxStream = GrooveboxStream.new()
	check(not stream.set_global("no_such_knob", 1.0), "unknown global should be refused")
	check(is_nan(stream.get_global("no_such_knob")), "and reads as NaN")
	check(stream.set_global("cutoff", 1000000.0), "cutoff should be accepted")
	near(stream.get_global("cutoff"), 18000.0, 0.01, "cutoff is clamped to its range")
	stream.set_global("tempo", 5000.0)
	near(stream.get_global("tempo"), 300.0, 0.01, "tempo is clamped")
	stream.set_global("length", 31.7)
	near(stream.get_global("length"), 32.0, 0.0001, "a stepped parameter is rounded")

	check(stream.set_track_param(KEYS, "cutoff", 1.0), "a synth track has a cutoff")
	near(stream.get_track_param(KEYS, "cutoff"), 30.0, 0.01, "clamped to its minimum")
	check(not stream.set_track_param(KICK, "cutoff", 500.0), "a kick has no cutoff")
	check(is_nan(stream.get_track_param(KICK, "cutoff")), "and it reads as NaN")
	check(not stream.set_track_param(99, "level", 0.5), "no such track")
	check(not stream.set_track_param(-1, "level", 0.5), "no such track")
	check(stream.set_track_param(KICK, "level", 0.25), "every track has a level")
	near(stream.get_track_param(KICK, "level"), 0.25, 0.0001, "and keeps it")
	stream.set_seed(1234)
	eq(stream.get_seed(), 1234, "the seed is kept")

	stream.reset()
	near(stream.get_global("tempo"), 120.0, 0.0001, "reset puts the tempo back")
	near(stream.get_global("cutoff"), 18000.0, 0.01, "and the cutoff")
	near(stream.get_track_param(KICK, "level"), 0.9, 0.0001, "and every track's level")


func test_describe_lists_every_parameter_with_its_range() -> void:
	var stream: GrooveboxStream = GrooveboxStream.new()
	var description: Dictionary = stream.describe()
	eq(description["max_steps"], 128, "longest pattern: eight bars (iteration 15, package A)")
	eq(description["notes_per_step"], 6, "notes per step")
	eq(description["steps_per_beat"], 4, "steps per beat")
	check(description["voices"] >= 6, "enough voices for a full step")

	var globals: Array = description["globals"]
	var global_names: Array[String] = []
	for param: Dictionary in globals:
		_check_param(stream, -1, param)
		global_names.append(param["name"])
	for wanted: String in [
		"tempo",
		"swing",
		"length",
		"cutoff",
		"fx",
		"fill",
		"fill_length",
		"roll_rate",
		"reverb_time",
		"tape_wow"
	]:
		check(wanted in global_names, "global parameter %s is described" % wanted)

	var tracks: Array = description["tracks"]
	eq(tracks.size(), stream.get_track_count(), "one entry per track")
	var ids: Array[String] = []
	for index: int in tracks.size():
		var track: Dictionary = tracks[index]
		eq(track["index"], index, "tracks are listed in engine order")
		ids.append(track["id"])
		var in_set: int = index % (DRUMS.size() + SYNTHS.size())
		var kind: String = DRUMS[in_set].trim_suffix("_b") if in_set < DRUMS.size() else "synth"
		eq(track["kind"], kind, "kind of %s" % track["id"])
		eq(track["set"], index / (DRUMS.size() + SYNTHS.size()), "%s is in its set" % track["id"])
		check(track["color"] is Color, "%s has a colour" % track["id"])
		check(track["home_pitch"] is int, "%s has a home pitch" % track["id"])
		check(track["chokes"] is String, "%s says what it chokes" % track["id"])
		var names: Array[String] = []
		for param: Dictionary in track["params"]:
			_check_param(stream, index, param)
			names.append(param["name"])
		for wanted: String in ["level", "pan", "echo", "reverb", "mute", "swing", "offset"]:
			check(wanted in names, "%s has %s" % [track["id"], wanted])
		if track["kind"] == "synth":
			for wanted: String in [
				"osc1_shape",
				"fm",
				"tine",
				"cutoff",
				"attack",
				"release",
				"lfo_rate",
				"spread",
				"chorus"
			]:
				check(wanted in names, "%s has %s" % [track["id"], wanted])
	var others: Array[String] = []
	for number: int in [2, 3, 4]:
		for id: String in DRUMS + SYNTHS:
			others.append("%s_%d" % [id, number])
	eq(ids, DRUMS + SYNTHS + others, "nine drums and then the three synths, and three more sets")
	eq(description["strips"].size(), 16, "the stage has a strip for each part of each set")
	eq(tracks[HAT]["chokes"], "open_hat", "the closed hat cuts off the open hat")
	eq(tracks[KICK]["chokes"], "", "and the kick cuts off nothing")
	eq(description["max_nudge"], 50, "how far a note can be nudged")
	eq(description["max_repeat"], 8, "how often a note can repeat in its step")
	var colors: Array[Color] = []
	for track: Dictionary in tracks:
		check(not track["color"] in colors, "%s has a colour of its own" % track["id"])
		colors.append(track["color"])


func test_state_reports_every_track() -> void:
	var stream: GrooveboxStream = GrooveboxStream.new()
	var state: Dictionary = stream.get_state()
	eq(state["step"], -1, "a stopped engine is on no step")
	eq(state["bar"], 0, "and in the first bar")
	check(not state["playing"], "and not playing")
	for per_track: String in ["levels", "notes", "voices"]:
		eq(state[per_track].size(), stream.get_track_count(), "one of %s per track" % per_track)
	for key: String in [
		"beat_phase", "cutoff", "fx", "fill", "peak", "frames_rendered", "block_frames"
	]:
		check(state.has(key), "the state has %s" % key)


func test_engine_is_mixed_by_godot_with_hits_exactly_on_the_beat() -> void:
	_start_hat_only()
	var mix_rate: float = AudioServer.get_mix_rate()
	var beat_frames: float = mix_rate * 60.0 / TEMPO
	var wanted: int = int(beat_frames * (BEATS_TO_HEAR + 0.5))

	var heard: PackedVector2Array = PackedVector2Array()
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while heard.size() < wanted and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		heard.append_array(_capture.get_buffer(_capture.get_frames_available()))
	var state: Dictionary = _stream.get_state()
	await _stop()

	check(state["frames_rendered"] > 0, "Godot never called the engine's mix")
	check(heard.size() >= wanted, "captured %d of %d frames in time" % [heard.size(), wanted])
	eq(_capture.get_discarded_frames(), 0, "the capture buffer overflowed")
	check(state["step"] >= 0, "the engine should report the step it is on")
	check(state["block_frames"] > 0, "the engine should report Godot's block size")

	var hits: Array[int] = _onsets(heard)
	check(hits.size() >= BEATS_TO_HEAR, "heard %d hits, wanted %d" % [hits.size(), BEATS_TO_HEAR])
	for index: int in range(1, hits.size()):
		# At 120 BPM a beat is a whole number of frames at any common mix rate.
		eq(float(hits[index] - hits[index - 1]), beat_frames, "frames between hits")
	print(
		(
			"    audio: mix rate %d Hz, block %d frames, %d hits %d frames apart"
			% [mix_rate, state["block_frames"], hits.size(), beat_frames]
		)
	)


func test_chords_and_live_notes_reach_the_engine() -> void:
	_start_stream()
	# A three-note chord held for the whole bar.
	_stream.set_step_notes(
		KEYS,
		0,
		PackedInt32Array([60, 64, 67]),
		PackedInt32Array([100, 90, 80]),
		PackedInt32Array([16, 16, 16]),
		PackedInt32Array([100, 100, 100]),
		PackedInt32Array(),
		PackedInt32Array()
	)
	_stream.set_playing(true)
	check(await _until_voices(KEYS, 3), "the chord's three notes should all sound")
	eq(_stream.get_state()["notes"][KEYS], 67, "the last note of the chord is reported")
	_stream.set_playing(false)
	check(await _until_voices(KEYS, 0), "stopping lets go of the chord")

	# A key held by hand sounds with the sequencer stopped, until it is let go.
	check(_stream.note_on(BASS, 40, 110), "a key goes down")
	check(await _until_voices(BASS, 1), "the held key should sound")
	eq(_stream.get_state()["step"], -1, "the sequencer is still stopped")
	check(_stream.note_off(BASS, 40), "the key comes up")
	check(await _until_voices(BASS, 0), "and the note ends")

	# A played note lets go by itself.
	_stream.set_track_param(KEYS, "release", 0.01)
	check(_stream.play_note(KEYS, 72, 100, 1), "a pad is tapped")
	check(await _until_voices(KEYS, 1), "it sounds")
	check(await _until_voices(KEYS, 0), "and ends without a note off")
	check(not _stream.note_on(99, 60, 100), "there is no track 99")
	await _stop()


func test_a_short_hit_is_reported_once_however_late_it_is_read() -> void:
	_start_stream()
	# A hat that is over in about 30 ms: shorter than the 93 ms Godot mixes
	# at a time when headless, so reading only the last block would miss it.
	_stream.set_track_param(HAT, "decay", 0.02)
	_stream.set_track_param(HAT, "level", 0.5)
	await _mix_for(0.3)
	_stream.get_state()

	for attempt: int in 3:
		check(_stream.note_on(HAT, 60, 127), "the hat is hit")
		# Long enough for the hit to be mixed and for it to have died away
		# several blocks ago, with nobody reading in between.
		await _mix_for(0.6)
		var state: Dictionary = _stream.get_state()
		eq(state["voices"][HAT], 0, "the hat is over by the time it is read")
		var level: float = state["levels"][HAT]
		check(level > 0.4, "hit %d is still reported: %f" % [attempt, level])
		check(level <= 0.5, "at the level it was played: %f" % level)
		check(state["peak"] > 0.05, "and so is the output's peak: %f" % state["peak"])
		var again: Dictionary = _stream.get_state()
		near(again["levels"][HAT], 0.0, 0.0001, "the hit is reported once")
		near(again["peak"], 0.0, 0.0001, "and so is the output's peak")
	await _stop()


func test_every_drum_plays_and_the_closed_hat_cuts_off_the_open_hat() -> void:
	_start_stream()
	for track: int in DRUMS.size():
		check(_stream.note_on(track, 60, 110), "%s is hit" % DRUMS[track])
		await _mix_for(0.15)
		var levels: PackedFloat32Array = _stream.get_state()["levels"]
		check(levels[track] > 0.02, "%s is heard: %f" % [DRUMS[track], levels[track]])
	_stream.all_notes_off()

	# Left alone, the open hat rings for a second or more.
	_stream.set_track_param(OPEN_HAT, "decay", 2.0)
	_stream.note_on(OPEN_HAT, 60, 127)
	check(await _until_voices(OPEN_HAT, 1), "the open hat rings")
	await _mix_for(0.3)
	eq(_stream.get_state()["voices"][OPEN_HAT], 1, "and goes on ringing")
	# The closed hat ends it.
	var hit_at: int = Time.get_ticks_msec()
	_stream.note_on(HAT, 60, 100)
	check(await _until_voices(OPEN_HAT, 0), "the closed hat cuts it off")
	var took: int = Time.get_ticks_msec() - hit_at
	check(took < 400, "at once, not when it would have ended anyway: %d ms" % took)
	# A muted closed hat does not.
	_stream.set_track_param(HAT, "mute", 1.0)
	_stream.note_on(OPEN_HAT, 60, 127)
	check(await _until_voices(OPEN_HAT, 1), "the open hat rings again")
	_stream.note_on(HAT, 60, 100)
	await _mix_for(0.4)
	eq(_stream.get_state()["voices"][OPEN_HAT], 1, "a muted closed hat leaves it alone")
	await _stop()


func test_nudge_repeat_swing_and_offset_land_on_the_exact_sample() -> void:
	_start_stream()
	var none: PackedInt32Array = PackedInt32Array()
	# Ticks short enough to leave silence between hits an eighth of a step
	# apart. The open hat is a second ticking voice, on a track of its own.
	for track: int in [HAT, OPEN_HAT]:
		_stream.set_track_param(track, "decay", 0.01)
	_stream.set_track_param(HAT, "swing", 0.75)
	_stream.set_track_param(OPEN_HAT, "offset", 0.375)
	# [step, nudge, repeat] on the hat.
	var hat: Array[Array] = [[0, 0, 1], [1, 0, 1], [4, 25, 1], [8, 0, 2], [11, -40, 3]]
	for note: Array in hat:
		_stream.set_step_notes(
			HAT,
			note[0],
			PackedInt32Array([60]),
			PackedInt32Array([127]),
			none,
			none,
			PackedInt32Array([note[1]]),
			PackedInt32Array([note[2]])
		)
	_stream.set_step_notes(
		OPEN_HAT, 14, PackedInt32Array([60]), PackedInt32Array([127]), none, none, none, none
	)
	_stream.set_global("tempo", TEMPO)
	_stream.set_playing(true)

	# Where each of those falls, worked out the way the engine does: the
	# step, plus the track's swing on odd steps, plus its offset, plus the
	# note's nudge, plus each repeat's share of a step.
	var per_step: float = AudioServer.get_mix_rate() * 60.0 / TEMPO / 4.0
	var expected: Array[int] = []
	for bar: int in 2:
		for note: Array in hat:
			var late: float = 0.75 * (1.0 / 3.0) if note[0] % 2 == 1 else 0.0
			var starts: float = bar * 16 + note[0] + late + note[1] / 100.0
			for again: int in note[2]:
				expected.append(ceili((starts + again * (1.0 / note[2])) * per_step))
		expected.append(ceili((bar * 16 + 14 + 0.375) * per_step))
	expected.sort()

	var hits: Array[int] = await _hits(expected.size())
	await _stop()
	check(hits.size() >= expected.size(), "heard %d hits of %d" % [hits.size(), expected.size()])
	if hits.size() < expected.size():
		return
	var found: Array[int] = []
	for index: int in expected.size():
		found.append(hits[index] - hits[0])
	eq(found, expected, "every hit on the sample it belongs on")


func test_a_roll_plays_on_exact_divisions_of_the_beat() -> void:
	_start_stream()
	var none: PackedInt32Array = PackedInt32Array()
	_stream.set_track_param(HAT, "decay", 0.01)
	# One hit on the first step, to know where the song began.
	_stream.set_step_notes(
		HAT, 0, PackedInt32Array([60]), PackedInt32Array([127]), none, none, none, none
	)
	_stream.set_global("tempo", TEMPO)
	var rates: PackedStringArray = _param(_stream.describe()["globals"], "roll_rate")["choices"]
	_stream.set_global("roll_rate", rates.find("1/32"))
	_stream.set_playing(true)
	check(not (await _hits(1)).is_empty(), "the song starts")
	check(_stream.roll_on(HAT, 60, 110), "a pad is held with repeat on")
	var hits: Array[int] = await _hits(12)
	check(_stream.roll_off(HAT), "and let go")
	await _mix_for(0.3)
	var settled: int = (await _hits(0)).size()
	await _mix_for(0.4)
	var after: int = (await _hits(0)).size() - settled
	await _stop()

	check(hits.size() >= 12, "the roll is heard: %d hits" % hits.size())
	# A thirty-second is half a step. Every hit is on a line of that grid,
	# counted from where the song began, to the sample.
	var spacing: float = AudioServer.get_mix_rate() * 60.0 / TEMPO / 4.0 / 2.0
	for index: int in range(1, hits.size()):
		var since_start: int = hits[index] - hits[0]
		var line: int = roundi(since_start / spacing)
		eq(since_start, ceili(line * spacing), "hit %d is on line %d" % [index, line])
		if index > 1:
			var lines: int = line - roundi((hits[index - 1] - hits[0]) / spacing)
			eq(lines, 1, "and one line after the hit before it")
	# Let go, only the pattern's own hit every bar is left.
	check(after <= 1, "the roll stops when the pad comes up: %d more hits" % after)
	check(not _stream.roll_on(99, 60, 100), "there is no track 99")


func test_a_fill_is_exact_repeats_with_the_seed_and_lands_on_the_bar_line() -> void:
	var first: Array[int] = await _fill_hits(7, true)
	var again: Array[int] = await _fill_hits(7, true)
	var other: Array[int] = await _fill_hits(8, true)
	check(first.size() >= 3, "a fill is heard: %s" % [first])
	eq(again, first, "the same seed plays the same fill")
	check(other != first, "another seed plays another")
	# Nothing until the fill takes over, half a bar in. Then every hit that
	# can be told apart is on a step or an even division of one.
	var per_step: float = AudioServer.get_mix_rate() * 60.0 / FILL_TEMPO / 4.0
	for hit: int in first:
		check(hit >= ceili(8 * per_step), "the fill waits for the end of the bar: %d" % hit)
		var twelfth: int = roundi(hit / per_step * 12.0)
		eq(hit, ceili(twelfth / 12.0 * per_step), "a hit of the fill is on the grid")
	# With the snare and the tom silenced, what is left is the cymbal and the
	# kick that mark the bar line: there, to the sample, and nowhere else.
	var landing: Array[int] = await _fill_hits(7, false)
	eq(landing, [ceili(16 * per_step)], "the fill lands on the next bar line")


## Plays a bar of nothing with the fill held, and the bar line after it.
## Returns where the hits were, in frames since the song began. Without
## `hands` the snare and the tom, which play the fill, are muted.
func _fill_hits(song_seed: int, hands: bool) -> Array[int]:
	_start_stream()
	var none: PackedInt32Array = PackedInt32Array()
	# Everything short, so that hits can be told apart.
	_stream.set_track_param(HAT, "decay", 0.01)
	_stream.set_track_param(SNARE, "body_decay", 0.02)
	_stream.set_track_param(SNARE, "noise_decay", 0.02)
	_stream.set_track_param(TOM, "decay", 0.05)
	_stream.set_track_param(CYMBAL, "decay", 0.03)
	_stream.set_track_param(KICK, "decay", 0.05)
	for track: int in [SNARE, TOM]:
		_stream.set_track_param(track, "mute", 0.0 if hands else 1.0)
	# One hit on the first step of two bars, to know where the song began.
	_stream.set_global("length", 32.0)
	_stream.set_step_notes(
		HAT, 0, PackedInt32Array([60]), PackedInt32Array([127]), none, none, none, none
	)
	_stream.set_global("tempo", FILL_TEMPO)
	_stream.set_global("fill", 1.0)
	_stream.set_global("fill_length", 8.0)
	_stream.set_seed(song_seed)
	_stream.set_playing(true)
	var bar_frames: float = AudioServer.get_mix_rate() * 60.0 / FILL_TEMPO * 4.0
	var filling: bool = false
	var landed: bool = false
	var hits: Array[int] = []
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		hits = await _hits(1)
		var state: Dictionary = _stream.get_state()
		filling = filling or state["fill"]
		landed = landed or (filling and state["levels"][CYMBAL] > 0.0)
		if not hits.is_empty() and _heard.size() - hits[0] > bar_frames * 1.3:
			break
	await _stop()
	check(filling, "the engine says when a fill is sounding")
	check(landed, "and the cymbal marks the bar line after it")
	var since_start: Array[int] = []
	for index: int in range(1, hits.size()):
		if hits[index] - hits[0] <= bar_frames + 1.0:
			since_start.append(hits[index] - hits[0])
	return since_start


## Captures for at least a frame, and until that many hits have been heard
## since the stream was started. Returns where they all start, in frames
## since then.
func _hits(wanted: int) -> Array[int]:
	var hits: Array[int] = []
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		_heard.append_array(_capture.get_buffer(_capture.get_frames_available()))
		hits = _onsets(_heard)
		if hits.size() >= wanted:
			break
	return hits


func _param(params: Array, name: String) -> Dictionary:
	for info: Dictionary in params:
		if info["name"] == name:
			return info
	return {}


## Lets Godot mix for a while with nobody reading the engine's state.
func _mix_for(seconds: float) -> void:
	await wall_seconds(seconds)


func _until_voices(track: int, wanted: int) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		var voices: PackedInt32Array = _stream.get_state()["voices"]
		if voices[track] == wanted:
			return true
		await get_tree().process_frame
	return false


## The hat is the shortest sound, so there is exact silence between hits.
func _start_hat_only() -> void:
	_start_stream()
	var none: PackedInt32Array = PackedInt32Array()
	for step: int in [0, 4, 8, 12]:
		# One hit: only the velocity matters to a drum.
		_stream.set_step_notes(
			HAT, step, PackedInt32Array([60]), PackedInt32Array([127]), none, none, none, none
		)
	_stream.set_global("tempo", TEMPO)
	_stream.set_playing(true)


## A fresh engine, mixed by Godot onto a bus of its own that is being captured.
func _start_stream() -> void:
	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS_NAME)
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = TIMEOUT_SECONDS
	AudioServer.add_bus_effect(bus, _capture)

	_heard = PackedVector2Array()
	_stream = GrooveboxStream.new()
	_player = AudioStreamPlayer.new()
	_player.stream = _stream
	_player.bus = BUS_NAME
	add_child(_player)
	_player.play()


## Godot's mixer lets go of a stopped playback a few mix cycles later, and
## reports it as a leaked instance if the process quits before that.
func _stop() -> void:
	var playback: WeakRef = weakref(_player.get_stream_playback())
	_stream.set_playing(false)
	_player.stop()
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while playback.get_ref() != null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(playback.get_ref() == null, "the mixer should release a stopped playback")
	AudioServer.remove_bus(AudioServer.get_bus_index(BUS_NAME))


## A described parameter has every field, a sensible range, and the engine
## really starts at its default and clamps to its range. `track` is -1 for a
## global parameter.
func _check_param(stream: GrooveboxStream, track: int, param: Dictionary) -> void:
	for key: String in PARAM_KEYS:
		if not param.has(key):
			check(false, "a described parameter is missing %s: %s" % [key, param])
			return
	var name: String = param["name"]
	var low: float = param["min"]
	var high: float = param["max"]
	var start: float = param["default"]
	check(low < high, "%s has a range" % name)
	check(start >= low and start <= high, "%s starts inside its range" % name)
	check(param["curve"] in ["lin", "exp", "step"], "%s has a known curve" % name)
	if param["curve"] == "exp":
		check(low > 0.0, "%s: an exponential knob cannot start at zero" % name)
	var choices: PackedStringArray = param["choices"]
	if not choices.is_empty():
		eq(choices.size(), int(high - low) + 1, "%s names each of its values" % name)
	if track < 0:
		near(stream.get_global(name), start, 0.0001, "%s starts at its default" % name)
		check(stream.set_global(name, high + 1000.0), "%s can be set" % name)
		near(stream.get_global(name), high, 0.0001, "%s is clamped to its maximum" % name)
		stream.set_global(name, start)
	else:
		near(stream.get_track_param(track, name), start, 0.0001, "%s starts at its default" % name)
		check(stream.set_track_param(track, name, low - 1000.0), "%s can be set" % name)
		near(stream.get_track_param(track, name), low, 0.0001, "%s is clamped" % name)
		stream.set_track_param(track, name, start)


func _onsets(frames: PackedVector2Array) -> Array[int]:
	var found: Array[int] = []
	var quiet: int = QUIET_RUN
	for index: int in frames.size():
		if frames[index].x == 0.0:
			quiet += 1
		else:
			if quiet >= QUIET_RUN:
				found.append(index)
			quiet = 0
	return found
