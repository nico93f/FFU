class_name LiveKeys
extends RefCounted
## Playing a track from the computer keyboard, laid out as a piano the way
## Ableton lays it out: A S D F G H J K are the white keys from C up to the
## next C, and W E T Y U the black keys between them.
##
## On a drum track the white keys are the drums instead, in the order of the
## tracks: A the kick, S the snare, D the clap, and so on up to K, and L the
## ninth, the second cymbal (iteration 16, package D).
##
## It is behind a switch (`on`), since those keys do other things otherwise.
## What is played goes through `note_on` and `note_off` of its song player
## (`music`: `Music` unless another is given), so it is recorded when record
## is on. The pads at the ends of the panel's rows play
## through here too (`start`, `stop`).

## Semitones above the C of the octave being played, by key.
const SEMITONES: Dictionary[Key, int] = {
	KEY_A: 0,
	KEY_W: 1,
	KEY_S: 2,
	KEY_E: 3,
	KEY_D: 4,
	KEY_F: 5,
	KEY_T: 6,
	KEY_G: 7,
	KEY_Y: 8,
	KEY_H: 9,
	KEY_U: 10,
	KEY_J: 11,
	KEY_K: 12,
}
## The keys that play the drum tracks, in the order of the tracks.
const DRUM_KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L]

var on: bool = false:
	set(value):
		on = value
		if not on:
			release_all()

## Counts every time something goes down or comes up, so that whatever shows
## what is held knows when to look again.
var changes: int = 0
## The song player it plays.
var music: SongPlayer

## The notes each thing that is down started, as (track, pitch). The things
## are keys of the computer keyboard, and anything else that plays through
## here under a name of its own, such as a pad of the panel.
var _down: Dictionary[Variant, Array] = {}


func _init(plays: SongPlayer = null) -> void:
	music = plays if plays != null else Music


## The letter of the key that plays a pitch, or "" if none does. `base` is
## the C the A key plays.
static func letter(pitch: int, base: int) -> String:
	var key: Variant = SEMITONES.find_key(pitch - base)
	return OS.get_keycode_string(key) if key != null else ""


## Takes a key going down or coming up. `base` is the pitch the A key plays,
## `velocity` how hard notes are hit and `chord` the chord helper (see
## `start`). Returns true if the key is one of the piano's, whether or not it
## played anything.
func handle(event: InputEventKey, base: int, velocity: int, chord: int = 0) -> bool:
	var key: Key = event.physical_keycode
	var drums: bool = music.song.tracks[music.selected].is_drum()
	var playable: bool = SEMITONES.has(key) or (drums and DRUM_KEYS.has(key))
	if not on or not playable or event.ctrl_pressed or event.alt_pressed:
		return false
	if event.pressed and not event.echo:
		var played: Vector2i = _note_for(key, base)
		if played.x >= 0:
			start(key, played.x, played.y, velocity, chord)
	elif not event.pressed:
		stop(key)
	return true


## Something goes down and plays a pitch on a track until `stop` is called
## for the same thing. With `chord` at 3, 4 or 5 a synth track plays the
## chord the key builds on that pitch instead of the one note.
func start(what: Variant, track: int, pitch: int, velocity: int, chord: int = 0) -> void:
	if _down.has(what):
		return
	var pitches: PackedInt32Array = PackedInt32Array([pitch])
	if chord > 0 and not music.song.tracks[track].is_drum():
		pitches = music.song.key.chord(pitch, chord)
	var sounding: Array[Vector2i] = []
	for each: int in pitches:
		if music.note_on(track, each, velocity):
			sounding.append(Vector2i(track, each))
	_down[what] = sounding
	changes += 1


## It comes back up.
func stop(what: Variant) -> void:
	for played: Vector2i in _down.get(what, []):
		music.note_off(played.x, played.y)
	_down.erase(what)
	changes += 1


## Whether something is holding this pitch on this track right now.
func is_holding(track: int, pitch: int) -> bool:
	for sounding: Array in _down.values():
		if sounding.has(Vector2i(track, pitch)):
			return true
	return false


## Let go of everything that is down.
func release_all() -> void:
	for what: Variant in _down.keys():
		stop(what)


## The track and pitch a key plays, or (-1, 0) if it plays nothing.
func _note_for(key: Key, base: int) -> Vector2i:
	var tracks: Array[Track] = music.song.tracks
	if not tracks[music.selected].is_drum():
		return Vector2i(music.selected, mini(base + SEMITONES[key], Note.MAX_PITCH))
	var drum: int = DRUM_KEYS.find(key)
	for index: int in music.song.drum_tracks(tracks[music.selected].set_index):
		if drum == 0:
			return Vector2i(index, Note.DRUM_PITCH)
		drum -= 1
	return Vector2i(-1, 0)
