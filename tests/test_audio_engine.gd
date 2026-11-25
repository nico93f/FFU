extends TestCase
## The Rust engine running inside Godot's own audio mixer. The test runner is
## headless, which means the dummy audio driver: everything is mixed for real,
## in real time, but nothing reaches the speakers.

const BUS_NAME: String = "GrooveboxTest"
const TEMPO: float = 120.0
const BEATS_TO_HEAR: int = 4
const TIMEOUT_SECONDS: float = 10.0
## Frames of exact silence that must come before a sound for it to count as a
## new hit rather than the tail of the last one.
const QUIET_RUN: int = 64
const HAT: int = 2

var _stream: GrooveboxStream
var _player: AudioStreamPlayer
var _capture: AudioEffectCapture


func test_set_param_rejects_unknown_names_and_clamps() -> void:
	var stream: GrooveboxStream = GrooveboxStream.new()
	check(not stream.set_param("no_such_knob", 1.0), "unknown name should be refused")
	check(stream.set_param("cutoff", 1000000.0), "cutoff should be accepted")
	near(stream.get_param("cutoff"), 18000.0, 0.01, "cutoff is clamped to its range")
	stream.set_tempo(5000.0)
	near(stream.get_tempo(), 300.0, 0.01, "tempo is clamped")
	eq(stream.get_state()["step"], -1, "a stopped engine is on no step")
	eq(stream.get_state()["levels"].size(), stream.get_track_count(), "one level per track")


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


## The hat is the shortest sound, so there is exact silence between hits.
func _start_hat_only() -> void:
	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS_NAME)
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = TIMEOUT_SECONDS
	AudioServer.add_bus_effect(bus, _capture)

	_stream = GrooveboxStream.new()
	for step: int in [0, 4, 8, 12]:
		_stream.set_step(HAT, step, 0)
	_stream.set_tempo(TEMPO)
	_player = AudioStreamPlayer.new()
	_player.stream = _stream
	_player.bus = BUS_NAME
	add_child(_player)
	_player.play()
	_stream.set_playing(true)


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
