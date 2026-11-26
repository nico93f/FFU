# gdlint: disable=max-public-methods
# (The whole game plays, edits and reads the music through this one node, so
# it has more public functions than the linter likes in a class.)
extends Node
## Autoload. The one place the rest of the game talks to the music.
##
## It owns the song (the data), has the Rust engine play it, and publishes what
## the song is doing right now. Anything that reacts to the music reads these
## values each frame. Anything that plays or edits (a panel, an instrument
## lying in the room) calls the functions here: play a note, release a note,
## edit the song, turn a parameter, load, save. Nothing else touches the
## engine.
##
## What is published here is what is being heard. The engine reports sound a
## little before it reaches the speakers, so its reports are held back by the
## output delay before they are published.
##
## Tracks are numbers here, 0 to 5 in the engine's order; `song.track_index`
## turns an id such as `&"keys"` into one. Parameters are the engine's own, by
## name and in its units; `describe()` lists them.

## The playhead reached a new step, as heard.
signal step_started(step: int)
## A different song is playing: everything about it may have changed.
signal song_loaded
## Something in the song changed: a note, a parameter, the key, or all of it.
signal song_changed
## Something was put right or refused: an unknown parameter, a song file that
## had to be clamped. Also printed, as a line starting "music:".
signal warned(message: String)

## The song the game starts with.
const DEFAULT_SONG: String = "res://songs/lofi.json"
## For `param_info`: the parameters of the whole song, not of one track.
const GLOBAL: int = -1
const SHUT_DOWN_TIMEOUT_MSEC: int = 2000
## The engine's mix peaks near full scale. This leaves some room below it.
const VOLUME_DB: float = -6.0
## `level()` measures each track against the loudest it has been lately. This
## is how long that memory takes to fade by half, in seconds.
const CEILING_HALF_LIFE: float = 8.0
## The least a track is measured against, so that silence is not divided by
## nothing. Far below anything audible.
const CEILING_FLOOR: float = 0.001
## Parameters in this group are played, not written into the song.
const PERFORM_GROUP: String = "perform"
## A recorded note is written a moment after its step has gone by, so the
## pattern does not play it on top of the hand that is still playing it.
const RECORD_MARGIN: float = 0.05


## A note played by hand while recording, on its way into the pattern.
class Take:
	var track: int
	var pitch: int
	var velocity: int
	## The step it will be written on.
	var step: int
	## When the key went down, and when the pattern can take the note, in
	## seconds on the clock `_now` reads.
	var pressed_at: float
	var due_at: float
	## In steps. 0 while the key is still down.
	var length: int = 0


## The song that is playing. Read anything; change it through the functions
## below.
var song: Song = Song.new()
## Index of the track the groovebox is pointed at. Published so that the world
## can mirror it. Setting it wraps round: one past the last track is the first.
var selected: int = 0:
	set(track):
		selected = posmod(track, song.tracks.size())
## Whether the loop is running, as last asked for.
var playing: bool = true
## Record: while this is on and the loop is running, notes played by hand
## (`note_on`, `note_off`, `play_note`) are also written into the pattern, on
## the nearest step and for as long as they were held. They add to what is
## there. Turning it off, or stopping the loop, writes what is still held.
var recording: bool = false:
	set(on):
		recording = on
		if not on:
			_finish_takes()

## The song as it is being heard right now.
var step: int = 0
## Which bar of the pattern `step` is in, from 0.
var bar: int = 0
var beat_phase: float = 0.0
var bar_phase: float = 0.0
## How open the master filter is, 0 (closed, muffled) to 1 (open).
var filter_open: float = 1.0
## How much the held effect has taken over, 0 to 1.
var fx: float = 0.0

var _stream: GrooveboxStream
var _player: AudioStreamPlayer
var _description: Dictionary = {}
## Parameter descriptions by name: of the whole song, and of each track.
var _globals: Dictionary[String, Dictionary] = {}
var _track_params: Array[Dictionary] = []
var _levels: PackedFloat32Array = PackedFloat32Array()
var _ceilings: PackedFloat32Array = PackedFloat32Array()
var _notes: PackedInt32Array = PackedInt32Array()
var _voices: PackedInt32Array = PackedInt32Array()
## Engine reports waiting to be published, oldest first.
var _reports: Array[Dictionary] = []
## When the values above were last published, on the clock `_now` reads.
var _published_at: float = 0.0
## Notes being recorded that are not in the pattern yet.
var _takes: Array[Take] = []
var _quitting: bool = false


func _ready() -> void:
	_stream = GrooveboxStream.new()
	_read_description()
	var count: int = _stream.get_track_count()
	_levels.resize(count)
	_ceilings.resize(count)
	_voices.resize(count)
	_notes.resize(count)
	_notes.fill(-1)

	_player = AudioStreamPlayer.new()
	_player.stream = _stream
	_player.volume_db = VOLUME_DB
	add_child(_player)
	_player.play()
	get_tree().auto_accept_quit = false
	if not open_song(DEFAULT_SONG):
		load_song(Song.new())
	set_playing(playing)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quitting:
		_quitting = true
		await shut_down()
		get_tree().quit()


func _process(delta: float) -> void:
	var now: float = _now()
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
	_publish(_reports[0]["state"], loudest, delta)
	_published_at = now
	_write_takes(now)


# --- reading the song as it plays ---


## How loud a track is right now, 0 to 1, measured against the loudest it has
## been lately. So a quiet track, or one that only plays soft notes, moves
## the world as much as a loud one, and its own accents still stand out.
## Unknown tracks read as silent.
func level(track: StringName) -> float:
	var index: int = song.track_index(track)
	return _levels[index] if index >= 0 else 0.0


## Where the note a track last played sits in the track's home register:
## 0 at `Track.home_pitch`, 1 two octaves above it, 0.5 before any note.
func pitch(track: StringName) -> float:
	var index: int = song.track_index(track)
	if index < 0 or _notes[index] < 0:
		return 0.5
	var above: float = _notes[index] - song.tracks[index].home_pitch
	return clampf(above / Track.HOME_SPAN, 0.0, 1.0)


## How many notes a track is sounding right now: 3 for a triad being held.
## Drum tracks read 1 while a hit rings.
func voices(track: StringName) -> int:
	var index: int = song.track_index(track)
	return _voices[index] if index >= 0 else 0


# --- transport ---


## Start or stop the loop. Starting always begins at the first step, with new
## dice for the notes that have a chance. Notes played by hand sound either
## way.
func set_playing(on: bool) -> void:
	if on and not _stream.is_playing():
		_stream.set_seed(randi())
	playing = on
	_stream.set_playing(on)
	if not on:
		_finish_takes()


# --- playing by hand ---


## A key goes down: the note sounds until `note_off`, whether or not the loop
## is running. On a drum track it is a hit and the pitch does not matter.
## Returns false if the engine could not take it.
func note_on(track: int, midi_pitch: int, velocity: int = Note.DEFAULT_VELOCITY) -> bool:
	if not _stream.note_on(track, midi_pitch, velocity):
		return false
	# A drum hit has no length to wait for.
	_begin_take(track, midi_pitch, velocity, 1 if song.tracks[track].is_drum() else 0)
	return true


## The key comes back up. Notes the pattern is playing are not affected.
func note_off(track: int, midi_pitch: int) -> bool:
	var now: float = _now()
	for take: Take in _takes:
		if take.track == track and take.pitch == midi_pitch and take.length == 0:
			take.length = _steps_held(take, now)
	return _stream.note_off(track, midi_pitch)


## A note that lets go by itself after `steps` sixteenths: the sound of a pad
## being tapped, or of a note just placed.
func play_note(
	track: int, midi_pitch: int, velocity: int = Note.DEFAULT_VELOCITY, steps: int = 1
) -> bool:
	if not _stream.play_note(track, midi_pitch, velocity, steps):
		return false
	_begin_take(track, midi_pitch, velocity, maxi(steps, 1))
	return true


## Sound a note that is never recorded, even with record on: for hearing a
## note that was just written into the pattern some other way, such as by
## pressing its pad.
func preview_note(
	track: int, midi_pitch: int, velocity: int = Note.DEFAULT_VELOCITY, steps: int = 1
) -> bool:
	return _stream.play_note(track, midi_pitch, velocity, steps)


## Lets go of every sounding note on every track.
func all_notes_off() -> void:
	_stream.all_notes_off()


# --- editing the song ---


## Put a note in the pattern, replacing the one that starts on the same step
## at the same pitch (on a drum track: the hit on that step, and pitch and
## length are ignored). Returns the note as stored, or null if it does not
## fit: no such track, a step outside the pattern, or a step that already
## starts as many notes as it can. It does not play the note; call
## `play_note` for that.
func put_note(
	track: int,
	at_step: int,
	midi_pitch: int = Note.DRUM_PITCH,
	velocity: int = Note.DEFAULT_VELOCITY,
	length: int = 1,
	chance: int = Note.MAX_CHANCE
) -> Note:
	if not _has_track(track) or at_step < 0 or at_step >= song.length:
		return null
	var wanted: Note = Note.new(at_step, midi_pitch, velocity, length, chance)
	var stored: Note = song.tracks[track].put(wanted)
	if stored == null:
		return null
	_push_step(track, at_step)
	song_changed.emit()
	return stored


## Take away the note that starts on a step at a pitch (on a drum track: the
## hit on that step). If it is sounding right now it still plays to its end.
## Returns whether there was one.
func remove_note(track: int, at_step: int, midi_pitch: int = Note.DRUM_PITCH) -> bool:
	if not _has_track(track) or not song.tracks[track].remove(at_step, midi_pitch):
		return false
	_push_step(track, at_step)
	song_changed.emit()
	return true


## Take away every note of a track.
func clear_track(track: int) -> void:
	if not _has_track(track):
		return
	song.tracks[track].clear()
	_stream.clear_track(track)
	song_changed.emit()


## Change the pattern length, in steps. Notes past a shorter end are kept, not
## played, and come back if the pattern is made longer again. With `repeat`,
## a longer pattern is filled by repeating what was there, the way doubling a
## pattern works on most grooveboxes.
func set_length(steps: int, repeat: bool = false) -> void:
	var old: int = song.length
	set_param("length", steps)
	if not repeat or song.length <= old:
		return
	for index: int in song.tracks.size():
		var track: Track = song.tracks[index]
		for at_step: int in range(old, song.length):
			track.clear_step(at_step)
			for note: Note in track.notes_at(at_step % old):
				track.put(Note.new(at_step, note.pitch, note.velocity, note.length, note.chance))
		_push_notes(index)
	song_changed.emit()


## Change the key. It only changes what is highlighted and what the chord
## helper builds; notes already written stay where they are.
func set_key(root: int, scale: String) -> void:
	if not SongKey.SCALES.has(scale):
		_warn('there is no scale "%s"' % scale)
		return
	song.key = SongKey.new(root, scale)
	song_changed.emit()


# --- parameters ---


## Everything the engine has, as `GrooveboxStream.describe()` returns it (see
## the iteration 2 spec): `globals`, a list of parameter descriptions, and
## `tracks`, each with its own `params` list. A description is `{name, label,
## group, min, max, default, curve, unit, choices}`; here `min`, `max` and
## `default` are rounded to what a display should show. `Param` turns values
## into knob positions and back.
func describe() -> Dictionary:
	return _description


## The description of one parameter: of the whole song, or of a track if one
## is given. Empty if there is none with that name.
func param_info(param: String, track: int = GLOBAL) -> Dictionary:
	if track == GLOBAL:
		return _globals.get(param, {})
	return _track_params[track].get(param, {}) if _has_track(track) else {}


## Set a parameter, in the engine's units: of the whole song, or of a track if
## one is given. The value is clamped to the parameter's range, and the song
## remembers it. Tempo, swing and pattern length are song parameters too
## (`tempo`, `swing`, `length`), and so is the held effect (`fx`), which is
## played and not remembered. Returns false, and warns, if there is no such
## parameter.
func set_param(param: String, value: float, track: int = GLOBAL) -> bool:
	var info: Dictionary = param_info(param, track)
	if info.is_empty():
		var where: String = "the song" if track == GLOBAL else "track %d" % track
		_warn('%s has no parameter "%s"' % [where, param])
		return false
	var fitted: float = Param.fit(info, value)
	if track != GLOBAL:
		song.tracks[track].params[param] = fitted
		_stream.set_track_param(track, param, fitted)
	else:
		match param:
			"tempo":
				song.tempo = fitted
			"swing":
				song.swing = fitted
			"length":
				song.length = int(fitted)
			_:
				if info["group"] != PERFORM_GROUP:
					song.params[param] = fitted
		_stream.set_global(param, fitted)
	song_changed.emit()
	return true


## The value of a parameter of the whole song, or of a track if one is given.
## NaN if there is none with that name.
func get_param(param: String, track: int = GLOBAL) -> float:
	var info: Dictionary = param_info(param, track)
	if info.is_empty():
		return NAN
	if track != GLOBAL:
		return song.tracks[track].params.get(param, info["default"])
	if info["group"] == PERFORM_GROUP:
		return _stream.get_global(param)
	var own: Dictionary[String, float] = {
		"tempo": song.tempo, "swing": song.swing, "length": song.length
	}
	return own.get(param, song.params.get(param, info["default"]))


# --- patches ---


## Copy a patch's values onto a track. `Patch.library(track.kind)` lists the
## ones that fit. Returns false, and warns, if the patch
## is for another kind of track.
func apply_patch(track: int, patch: Patch) -> bool:
	if not _has_track(track) or patch == null or patch.kind != song.tracks[track].kind:
		_warn("that patch does not fit track %d" % track)
		return false
	for param: String in patch.params:
		set_param(param, patch.params[param], track)
	song.tracks[track].patch = patch.name
	song_changed.emit()
	return true


## Keep a track's sound as a patch under a name: every parameter of the sound,
## but not its place in the mix. It is written to the player's own patches
## unless a path is given. Returns the patch, or null if it could not be
## written.
func save_patch(track: int, patch_name: String, path: String = "") -> Patch:
	if not _has_track(track):
		return null
	var patch: Patch = Patch.new()
	patch.name = patch_name
	patch.kind = song.tracks[track].kind
	for param: String in _track_params[track]:
		if not param in Patch.NOT_IN_A_PATCH:
			patch.params[param] = get_param(param, track)
	var target: String = Patch.user_path(patch.kind, patch_name) if path.is_empty() else path
	if patch.save_file(target) != OK:
		_warn("could not write %s" % target)
		return null
	song.tracks[track].patch = patch_name
	song_changed.emit()
	return patch


# --- songs ---


## Replace the whole song. It starts from the top if the loop is running.
## Values outside the engine's ranges are clamped and unknown parameters are
## dropped, each with a warning.
func load_song(new_song: Song) -> void:
	song = new_song
	selected = clampi(selected, 0, song.tracks.size() - 1)
	for message: String in song.warnings:
		_warn(message)
	_takes.clear()
	_push_song()
	_ceilings.fill(0.0)
	if playing:
		set_playing(false)
		set_playing(true)
	song_loaded.emit()
	song_changed.emit()


## Load a song file: a template from `Song.TEMPLATE_DIR`, or one the player
## saved in `Song.USER_DIR`. Returns false, warns and keeps the current song
## if the file is not a song.
func open_song(path: String) -> bool:
	var loaded: Song = Song.load_file(path)
	if loaded == null:
		_warn("%s is not a song file" % path)
		return false
	load_song(loaded)
	return true


## Save the song. With no path it goes to the player's own songs, in a file
## named after the song. Returns the path written, or "" if it failed.
func save_song(path: String = "") -> String:
	var target: String = path
	if target.is_empty():
		var file: String = "%s.%s" % [Song.file_name(song.name), Song.EXTENSION]
		target = Song.USER_DIR.path_join(file)
	if song.save_file(target) != OK:
		_warn("could not write %s" % target)
		return ""
	return target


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


## Reads what the engine has and checks that `Song` agrees with it.
func _read_description() -> void:
	_description = _stream.describe()
	assert(_description["max_steps"] == Song.MAX_STEPS, "Song.MAX_STEPS must be the engine's")
	assert(_description["notes_per_step"] == Song.NOTES_PER_STEP, "Song.NOTES_PER_STEP likewise")
	assert(_description["steps_per_bar"] == Song.STEPS_PER_BAR, "Song.STEPS_PER_BAR likewise")
	for info: Dictionary in _description["globals"]:
		_globals[info["name"]] = _tidy(info)
	var described: Array = _description["tracks"]
	assert(described.size() == song.tracks.size(), "Song must list the engine's tracks")
	for index: int in described.size():
		var track: Track = song.tracks[index]
		var same: bool = (
			track.id == described[index]["id"] and track.kind == described[index]["kind"]
		)
		assert(same, "Song must list the engine's tracks, in the engine's order")
		var by_name: Dictionary[String, Dictionary] = {}
		for info: Dictionary in described[index]["params"]:
			by_name[info["name"]] = _tidy(info)
		_track_params.append(by_name)


## The engine works in 32-bit floats, so its 0.3 arrives as 0.30000001192.
func _tidy(info: Dictionary) -> Dictionary:
	for field: String in ["min", "max", "default"]:
		info[field] = Song.tidy(info[field])
	return info


func _has_track(track: int) -> bool:
	return track >= 0 and track < song.tracks.size()


func _warn(message: String) -> void:
	print("music: ", message)
	warned.emit(message)


## Hand the whole song to the engine. A song only says where it differs from
## the engine's defaults, so the engine is reset first.
func _push_song() -> void:
	_stream.reset()
	song.tempo = _load_value(_globals["tempo"], song.tempo, "song")
	song.swing = _load_value(_globals["swing"], song.swing, "song")
	song.length = int(_load_value(_globals["length"], song.length, "song"))
	_stream.set_global("tempo", song.tempo)
	_stream.set_global("swing", song.swing)
	_stream.set_global("length", song.length)
	_load_params(song.params, _globals, "song")
	for param: String in song.params:
		_stream.set_global(param, song.params[param])
	for index: int in song.tracks.size():
		var track: Track = song.tracks[index]
		_load_params(track.params, _track_params[index], track.id)
		for param: String in track.params:
			_stream.set_track_param(index, param, track.params[param])
		_push_notes(index)


## Puts right the parameters of a song that is being loaded: drops the ones
## the engine does not have or that are not stored, and clamps the rest.
func _load_params(
	values: Dictionary[String, float], known: Dictionary[String, Dictionary], where: String
) -> void:
	for param: String in values.keys():
		if not known.has(param):
			_warn('%s: there is no parameter "%s"' % [where, param])
			values.erase(param)
		elif known[param]["group"] == PERFORM_GROUP:
			_warn('%s: "%s" is played, not stored in a song' % [where, param])
			values.erase(param)
		else:
			values[param] = _load_value(known[param], values[param], where)


func _load_value(info: Dictionary, value: float, where: String) -> float:
	var fitted: float = Param.fit(info, value)
	if fitted != value:
		_warn(
			(
				"%s: %s is %s, outside %s to %s"
				% [where, info["name"], value, info["min"], info["max"]]
			)
		)
	return fitted


## Give the engine every note of a track.
func _push_notes(track: int) -> void:
	_stream.clear_track(track)
	var last: int = -1
	for note: Note in song.tracks[track].notes:
		if note.step != last:
			last = note.step
			_push_step(track, last)


## Give the engine the notes that start on one step of a track.
func _push_step(track: int, at_step: int) -> void:
	var pitches: PackedInt32Array = PackedInt32Array()
	var velocities: PackedInt32Array = PackedInt32Array()
	var lengths: PackedInt32Array = PackedInt32Array()
	var chances: PackedInt32Array = PackedInt32Array()
	for note: Note in song.tracks[track].notes_at(at_step):
		pitches.append(note.pitch)
		velocities.append(note.velocity)
		lengths.append(note.length)
		chances.append(note.chance)
	_stream.set_step_notes(track, at_step, pitches, velocities, lengths, chances)


# --- recording ---


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _step_seconds() -> float:
	return 60.0 / song.tempo / Song.STEPS_PER_BEAT


## Start recording a note that was just played, if recording is on. `length`
## is 0 for a key that is being held.
func _begin_take(track: int, midi_pitch: int, velocity: int, length: int) -> void:
	if not recording or not playing or not _stream.is_playing():
		return
	var now: float = _now()
	# Where the loop is as heard, in steps: the step the playhead is on plus
	# how far into it, read off the beat, which runs evenly.
	var into_beat: float = beat_phase * Song.STEPS_PER_BEAT - step % Song.STEPS_PER_BEAT
	into_beat = fposmod(into_beat + 2.0, Song.STEPS_PER_BEAT) - 2.0
	var heard: float = step + into_beat + (now - _published_at) / _step_seconds()
	# The nearest step, given that swing makes every second one late.
	var nearest: int = 0
	var ahead: float = INF
	for candidate: int in [floori(heard) - 1, floori(heard), floori(heard) + 1]:
		var late: float = song.swing / 3.0 if posmod(candidate, 2) == 1 else 0.0
		if absf(candidate + late - heard) < absf(ahead):
			nearest = candidate
			ahead = candidate + late - heard
	var take: Take = Take.new()
	take.track = track
	take.pitch = midi_pitch
	take.velocity = velocity
	take.step = posmod(nearest, song.length)
	take.pressed_at = now
	take.due_at = now + maxf(ahead, 0.0) * _step_seconds() + RECORD_MARGIN
	take.length = length
	_takes.append(take)


func _steps_held(take: Take, now: float) -> int:
	return clampi(roundi((now - take.pressed_at) / _step_seconds()), 1, song.length)


## Write the recorded notes whose key is up and whose step has gone by.
func _write_takes(now: float) -> void:
	for take: Take in _takes.duplicate():
		if take.length > 0 and now >= take.due_at:
			_takes.erase(take)
			put_note(take.track, take.step, take.pitch, take.velocity, take.length)


## Write every recorded note now, as long as it has been held so far.
func _finish_takes() -> void:
	var now: float = _now()
	for take: Take in _takes:
		if take.length == 0:
			take.length = _steps_held(take, now)
		put_note(take.track, take.step, take.pitch, take.velocity, take.length)
	_takes.clear()


## Seconds between the engine reporting a sound and that sound being heard:
## on average half a mix block, plus the output device's own delay.
func _output_delay() -> float:
	var block_frames: int = _reports[0]["state"]["block_frames"]
	return block_frames / AudioServer.get_mix_rate() / 2.0 + AudioServer.get_output_latency()


func _publish(state: Dictionary, loudest: PackedFloat32Array, delta: float) -> void:
	var engine_step: int = state["step"]
	var new_step: int = maxi(engine_step, 0)
	beat_phase = state["beat_phase"]
	bar = new_step / Song.STEPS_PER_BAR
	var beat: int = (new_step % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT
	bar_phase = (beat + beat_phase) / (Song.STEPS_PER_BAR / Song.STEPS_PER_BEAT)
	fx = state["fx"]
	filter_open = Param.position(_globals["cutoff"], state["cutoff"])
	# The engine reports each track's level after its velocity and volume, so
	# it tops out somewhere below 1 that depends on both. Measuring it against
	# the loudest the track has been lately gives every track the whole range.
	var fade: float = pow(0.5, delta / CEILING_HALF_LIFE)
	for index: int in _levels.size():
		_ceilings[index] = maxf(maxf(loudest[index], _ceilings[index] * fade), CEILING_FLOOR)
		_levels[index] = clampf(loudest[index] / _ceilings[index], 0.0, 1.0)
	_notes = state["notes"]
	_voices = state["voices"]
	if new_step != step:
		step = new_step
		if engine_step >= 0:
			step_started.emit(step)
