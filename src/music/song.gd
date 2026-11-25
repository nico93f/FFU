class_name Song
extends RefCounted
## The song as data: tracks, their patterns, tempo and the scale notes snap to.
##
## This is the model. The audio engine only plays it; anything that edits the
## song changes this and `Music` pushes the change to the engine.
##
## The scale is the first "helping wheel": melodic tracks can only place notes
## that belong to it, so whatever the player draws is in key.

const STEPS: int = 16
const NOTE_ROWS: int = 8
const MIN_TEMPO: float = 70.0
const MAX_TEMPO: float = 170.0
## Minor pentatonic: any combination of these notes sounds fine together.
const SCALE: Array[int] = [0, 3, 5, 7, 10]

var tempo: float = 118.0
var tracks: Array[Track] = []


func _init() -> void:
	tracks = [
		Track.new(&"kick", "KICK", Track.Kind.DRUM, Color(1.0, 0.36, 0.3)),
		Track.new(&"snare", "SNARE", Track.Kind.DRUM, Color(1.0, 0.75, 0.25)),
		Track.new(&"hat", "HAT", Track.Kind.DRUM, Color(0.95, 0.95, 0.6)),
		Track.new(&"bass", "BASS", Track.Kind.NOTES, Color(0.35, 0.6, 1.0), 33),
		Track.new(&"keys", "KEYS", Track.Kind.NOTES, Color(0.3, 0.9, 0.75), 45),
		Track.new(&"lead", "LEAD", Track.Kind.NOTES, Color(0.85, 0.4, 1.0), 57),
	]


## A loop to start from, so the room is alive before the player touches anything.
static func starter() -> Song:
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].steps[step] = 0
	for step: int in [4, 12]:
		song.tracks[1].steps[step] = 0
	for step: int in [2, 6, 10, 14]:
		song.tracks[2].steps[step] = 0
	var bass: Dictionary[int, int] = {0: 0, 3: 0, 6: 2, 8: 0, 11: 0, 14: 3}
	for step: int in bass:
		song.tracks[song.track_index(&"bass")].steps[step] = bass[step]
	var lead: Dictionary[int, int] = {0: 3, 2: 5, 5: 4, 8: 3, 10: 6, 13: 5}
	for step: int in lead:
		song.tracks[song.track_index(&"lead")].steps[step] = lead[step]
	return song


func track_index(id: StringName) -> int:
	for i: int in tracks.size():
		if tracks[i].id == id:
			return i
	return -1


## The MIDI note a NOTES track plays for a row of the note grid.
func note_for(track: Track, row: int) -> int:
	var octave: int = row / SCALE.size()
	return track.base_note + octave * 12 + SCALE[row % SCALE.size()]
