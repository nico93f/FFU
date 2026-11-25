extends Node
## Autoload. The one place the rest of the game talks to the music.
##
## It owns the song (the data), has the Rust engine play it, and publishes what
## the song is doing right now. Anything that reacts to the music reads these
## values each frame; anything that edits the music calls the functions here.
## Nothing else touches the engine.
##
## What is published here is what is being heard. The engine reports sound a
## little before it reaches the speakers, so its reports are held back by the
## output delay before they are published.

signal step_started(step: int)
signal song_changed

const STEPS_PER_BAR: int = Song.STEPS
const STEPS_PER_BEAT: int = 4
## What the filter knob sweeps between, in Hz. Exponential, so the knob feels
## even from end to end.
const CUTOFF_CLOSED_HZ: float = 110.0
const CUTOFF_OPEN_HZ: float = 18000.0
## The resonance knob stops short of the point where the filter screams.
const RESONANCE_MIN: float = 0.05
const RESONANCE_MAX: float = 0.82
## Semitones from a melodic track's lowest row to its highest.
const NOTE_SPAN: float = 17.0
const SHUT_DOWN_TIMEOUT_MSEC: int = 2000
## The engine's mix peaks near full scale. This leaves some room below it.
const VOLUME_DB: float = -6.0
## How hard and how long a step of the first prototype's grid is played. The
## grid has no velocity or length yet, so every step is a full hit.
const STEP_VELOCITY: int = 127
const STEP_LENGTH: int = 1
## Drum tracks ignore pitch; the engine still wants one.
const DRUM_NOTE: int = 60

var song: Song = Song.starter()
## Index of the track the groovebox is editing.
var selected: int = 0
## Whether the loop is running, as last asked for.
var playing: bool = true
## Knob positions, 0 to 1, as last set.
var cutoff: float = 1.0
var resonance: float = 0.2

## The song as it is being heard right now.
var step: int = 0
var beat_phase: float = 0.0
var bar_phase: float = 0.0
## How open the master filter is, 0 (closed, muffled) to 1 (open).
var filter_open: float = 1.0
## How much the held effect has taken over, 0 to 1.
var fx: float = 0.0

var _stream: GrooveboxStream
var _player: AudioStreamPlayer
var _levels: PackedFloat32Array = PackedFloat32Array()
var _notes: PackedInt32Array = PackedInt32Array()
var _gains: PackedFloat32Array = PackedFloat32Array()
## Engine reports waiting to be published, oldest first.
var _reports: Array[Dictionary] = []
var _quitting: bool = false


func _ready() -> void:
	_stream = GrooveboxStream.new()
	assert(
		_stream.get_track_count() == song.tracks.size(),
		"Song.tracks must list the engine's tracks, in the engine's order"
	)
	for index: int in song.tracks.size():
		_gains.append(_stream.get_track_param(index, "level"))
	_levels.resize(song.tracks.size())
	_notes.resize(song.tracks.size())
	_notes.fill(Track.EMPTY)

	_player = AudioStreamPlayer.new()
	_player.stream = _stream
	_player.volume_db = VOLUME_DB
	add_child(_player)
	_player.play()
	_push_song()
	set_cutoff(cutoff)
	set_resonance(resonance)
	_stream.set_playing(playing)
	get_tree().auto_accept_quit = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quitting:
		_quitting = true
		await shut_down()
		get_tree().quit()


func _process(_delta: float) -> void:
	var now: float = Time.get_ticks_usec() / 1000000.0
	_reports.append({"at": now, "state": _stream.get_state()})
	var heard_at: float = now - _output_delay()
	# A frame can be longer than a mix block, and then more than one report
	# has come due. The newest is published, but with the loudest level of
	# all of them, so a short hit is never skipped.
	var loudest: PackedFloat32Array = PackedFloat32Array(_reports[0]["state"]["levels"])
	while _reports.size() > 1 and _reports[1]["at"] <= heard_at:
		_reports.pop_front()
		var levels: PackedFloat32Array = _reports[0]["state"]["levels"]
		for index: int in loudest.size():
			loudest[index] = maxf(loudest[index], levels[index])
	_publish(_reports[0]["state"], loudest)


# --- reading the song as it plays ---


## How loud a track is right now, 0 to 1. Unknown tracks read as silent.
func level(track: StringName) -> float:
	var index: int = song.track_index(track)
	return _levels[index] if index >= 0 else 0.0


## Pitch of the note a melodic track last played, 0 (lowest) to 1 (highest).
func pitch(track: StringName) -> float:
	var index: int = song.track_index(track)
	if index < 0 or _notes[index] == Track.EMPTY:
		return 0.5
	return clampf((_notes[index] - song.tracks[index].base_note) / NOTE_SPAN, 0.0, 1.0)


func selected_track() -> Track:
	return song.tracks[selected]


## Whether pad `index` of the groovebox is lit for the track being edited.
func pad_lit(index: int) -> bool:
	return selected_track().is_on(index)


func selected_color() -> Color:
	return selected_track().color


# --- playing the groovebox ---


## Replace the whole song.
func load_song(new_song: Song) -> void:
	song = new_song
	selected = 0
	_push_song()
	song_changed.emit()


func select(track_index: int) -> void:
	selected = posmod(track_index, song.tracks.size())


## Start or stop the loop. Starting always begins at the first step.
func set_playing(on: bool) -> void:
	playing = on
	_stream.set_playing(on)


func set_tempo(bpm: float) -> void:
	song.tempo = clampf(bpm, Song.MIN_TEMPO, Song.MAX_TEMPO)
	_stream.set_global("tempo", song.tempo)


## Turn the filter knob: 0 is closed and muffled, 1 is fully open.
func set_cutoff(openness: float) -> void:
	cutoff = clampf(openness, 0.0, 1.0)
	_stream.set_global("cutoff", CUTOFF_CLOSED_HZ * pow(CUTOFF_OPEN_HZ / CUTOFF_CLOSED_HZ, cutoff))


func set_resonance(amount: float) -> void:
	resonance = clampf(amount, 0.0, 1.0)
	_stream.set_global("resonance", lerpf(RESONANCE_MIN, RESONANCE_MAX, resonance))


## Hold or release the performance effect.
func hold_fx(held: bool) -> void:
	_stream.set_global("fx", 1.0 if held else 0.0)


## Set one step of a track: `Track.EMPTY` clears it, 0 is a drum hit, and for
## melodic tracks the value is the row of the note grid. With the loop stopped
## the new step is played once, so editing is never silent.
func set_step(track_index: int, step_index: int, value: int) -> void:
	var track: Track = song.tracks[track_index]
	if track.steps[step_index] == value:
		return
	track.steps[step_index] = value
	var note: int = _engine_note(track, value)
	_push_step(track_index, step_index, note)
	if not playing and note != Track.EMPTY:
		_stream.play_note(track_index, note, STEP_VELOCITY, STEP_LENGTH)
	song_changed.emit()


## Stop the engine and wait for Godot's mixer to let go of it. Call before
## quitting: a stream still playing at exit is reported as a leaked instance.
func shut_down() -> void:
	if _player == null or not _player.playing:
		return
	var playback: WeakRef = weakref(_player.get_stream_playback())
	_stream.set_playing(false)
	_player.stop()
	var deadline: int = Time.get_ticks_msec() + SHUT_DOWN_TIMEOUT_MSEC
	while playback.get_ref() != null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


# --- the engine ---


func _push_song() -> void:
	_stream.set_global("tempo", song.tempo)
	_stream.set_global("length", Song.STEPS)
	for track_index: int in song.tracks.size():
		var track: Track = song.tracks[track_index]
		_stream.clear_track(track_index)
		for step_index: int in Song.STEPS:
			_push_step(track_index, step_index, _engine_note(track, track.steps[step_index]))


## Give the engine one step of the grid: a single note, or nothing.
func _push_step(track_index: int, step_index: int, note: int) -> void:
	var none: PackedInt32Array = PackedInt32Array()
	if note == Track.EMPTY:
		_stream.set_step_notes(track_index, step_index, none, none, none, none)
		return
	_stream.set_step_notes(
		track_index,
		step_index,
		PackedInt32Array([note]),
		PackedInt32Array([STEP_VELOCITY]),
		PackedInt32Array([STEP_LENGTH]),
		none
	)


## What the engine should play for a step value: a MIDI note, or EMPTY.
func _engine_note(track: Track, value: int) -> int:
	if value == Track.EMPTY:
		return Track.EMPTY
	if track.kind == Track.Kind.NOTES:
		return song.note_for(track, value)
	return DRUM_NOTE


## Seconds between the engine reporting a sound and that sound being heard:
## on average half a mix block, plus the output device's own delay.
func _output_delay() -> float:
	var block_frames: int = _reports[0]["state"]["block_frames"]
	return block_frames / AudioServer.get_mix_rate() / 2.0 + AudioServer.get_output_latency()


func _publish(state: Dictionary, levels: PackedFloat32Array) -> void:
	var engine_step: int = state["step"]
	var new_step: int = maxi(engine_step, 0)
	beat_phase = state["beat_phase"]
	bar_phase = (new_step / STEPS_PER_BEAT + beat_phase) / (STEPS_PER_BAR / STEPS_PER_BEAT)
	fx = state["fx"]
	var hz: float = state["cutoff"]
	filter_open = clampf(
		log(hz / CUTOFF_CLOSED_HZ) / log(CUTOFF_OPEN_HZ / CUTOFF_CLOSED_HZ), 0.0, 1.0
	)
	for index: int in _levels.size():
		# The engine reports levels after each track's volume. Dividing that
		# back out gives every track the same 0 to 1 range for visuals.
		_levels[index] = clampf(levels[index] / maxf(_gains[index], 0.001), 0.0, 1.0)
	_notes = state["notes"]
	if new_step != step:
		step = new_step
		if engine_step >= 0:
			step_started.emit(step)
