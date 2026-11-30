class_name MusicCase
extends TestCase
## What the tests of the `Music` autoload share: the tracks by number, a beat
## to play, and ways to start a song, wait for something, and listen.
##
## Songs are built in code, on the engine's default sounds, so these tests do
## not depend on the notes or levels of the shipped templates. Those have
## tape hiss, which also keeps sounding when the loop is stopped.

const TIMEOUT_SECONDS: float = 5.0
const MASTER: int = 0
const STEPS: int = Song.STEPS_PER_BAR
## Fast, so a bar goes by in a second (or less) of test time.
const TEMPO: float = 240.0
const FASTEST_TEMPO: float = 300.0
const SCRATCH: String = "res://.shots/tests"
## What counts as quiet on the master bus when looking for where hits start.
## The reverb of an earlier test rings on below this for a while; a hit is
## far above it.
const QUIET_LEVEL: float = 0.001
## Frames that must be that quiet before a sound for it to count as a new hit
## rather than the tail of the last one.
const QUIET_RUN: int = 64
## A hit found that way is within this many frames of where it starts: its
## very first samples can be small.
const HIT_SLACK: float = 4.0
## A hit also rises to this within `HIT_RISE` frames of where it starts (the
## short hats of these tests peak near 0.05, and pass 0.01 in five frames).
## A noisy hit's tail does not: while it fades through `QUIET_LEVEL` it can
## stay under it for `QUIET_RUN` frames and then come back just over it, a
## dozen milliseconds after the hit, and that is not a hit.
const HIT_LEVEL: float = 0.01
const HIT_RISE: int = 32
const KICK: int = 0
const SNARE: int = 1
const CLAP: int = 2
const HAT: int = 3
const OPEN_HAT: int = 4
const TOM: int = 5
const CYMBAL: int = 7
## The second cymbal (iteration 16, package D), which moved the synths up one.
const CYMBAL_B: int = 8
const BASS: int = 9
const KEYS: int = 10
const LEAD: int = 11

var _capture: AudioEffectCapture
var _warnings: Array[String] = []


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
## the load, and the tail of the last test's song would count. `quietly`
## also waits for the master bus to be quiet, for a test that finds hits
## there: the reverb of whatever played before rings on after its notes,
## for a second or more after the song the game starts with.
func _start(song: Song, quietly: bool = false) -> void:
	Music.recording = false
	Music.armed.clear()
	Music.set_playing(false)
	Music.set_param("fx", 0.0)
	await _silence()
	Music.load_song(song)
	Music.set_param("fx", 0.0)
	await _silence()
	if quietly:
		await _quiet()
	Music.set_playing(true)


## Wait until nothing is sounding any more, in what the engine has mixed
## since this was called. Until `Music` has heard a mix begun after it,
## what it says can be older than what was asked of it: right after the
## game starts it says nothing is sounding, having heard nothing yet, though
## the song it starts with is about to; right after a load, it reports the
## last song's filter. (Tests that run first in their process met both.)
func _silence() -> void:
	await _heard_anew()
	var silent: Callable = func() -> bool:
		for track: Track in Music.song.tracks:
			if Music.voices(track.id) > 0 or Music.level(track.id) > 0.0:
				return false
		return true
	await _until(silent)


## Wait until `Music` has heard two mixes of the engine since now: the second
## was begun after this was called, and its blocks read every parameter set
## before.
func _heard_anew() -> void:
	var seen: Array[int] = [Music.frames_heard, 0]
	var anew: Callable = func() -> bool:
		if Music.frames_heard != seen[0]:
			seen[0] = Music.frames_heard
			seen[1] += 1
		return seen[1] >= 2
	await _until(anew)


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


## Waits until the master bus has gone quiet: the last test's reverb and
## echoes ring on after its notes are over.
func _quiet() -> void:
	_listen()
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 2000.0)
	while Time.get_ticks_msec() < deadline:
		await wall_seconds(0.1)
		if _loudest(_capture.get_buffer(_capture.get_frames_available())) < QUIET_LEVEL / 2.0:
			break
	_stop_listening()


## Listens to the master bus for some seconds and returns where hits start,
## in frames, each within `HIT_SLACK` frames.
func _hits_heard(seconds: float) -> Array[int]:
	_listen()
	await wall_seconds(seconds)
	var heard: Array[int] = _onsets(_capture.get_buffer(_capture.get_frames_available()))
	_stop_listening()
	return heard


## Where sound starts after a stretch of quiet, and is loud enough to be a hit.
func _onsets(frames: PackedVector2Array) -> Array[int]:
	var found: Array[int] = []
	var quiet: int = QUIET_RUN
	for index: int in frames.size():
		if absf(frames[index].x) < QUIET_LEVEL:
			quiet += 1
		else:
			if quiet >= QUIET_RUN and _rises(frames, index):
				found.append(index)
			quiet = 0
	return found


func _rises(frames: PackedVector2Array, from: int) -> bool:
	for index: int in range(from, mini(from + HIT_RISE, frames.size())):
		if absf(frames[index].x) >= HIT_LEVEL:
			return true
	return false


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
