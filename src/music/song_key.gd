class_name SongKey
extends RefCounted
## The key of a song: a root note and a scale.
##
## The engine knows nothing about keys and plays any pitch. The key is the
## game's map of which notes belong together: it says what to highlight, and
## it builds chords for someone who has never heard the word.

## Chord sizes for `chord`: how many notes it has.
const TRIAD: int = 3
const SEVENTH: int = 4
const NINTH: int = 5

const DEFAULT_SCALE: String = "major"
## Every scale, as semitones above the root. The names are what song files
## store.
const SCALES: Dictionary[String, Array] = {
	"major": [0, 2, 4, 5, 7, 9, 11],
	"minor": [0, 2, 3, 5, 7, 8, 10],
	"dorian": [0, 2, 3, 5, 7, 9, 10],
	"phrygian": [0, 1, 3, 5, 7, 8, 10],
	"lydian": [0, 2, 4, 6, 7, 9, 11],
	"mixolydian": [0, 2, 4, 5, 7, 9, 10],
	"harmonic_minor": [0, 2, 3, 5, 7, 8, 11],
	"major_pentatonic": [0, 2, 4, 7, 9],
	"minor_pentatonic": [0, 3, 5, 7, 10],
}
## What to call each scale on a display, in the order of `scale_names()`.
const SCALE_LABELS: Dictionary[String, String] = {
	"major": "Major",
	"minor": "Minor",
	"dorian": "Dorian",
	"phrygian": "Phrygian",
	"lydian": "Lydian",
	"mixolydian": "Mixolydian",
	"harmonic_minor": "Harmonic minor",
	"major_pentatonic": "Major pentatonic",
	"minor_pentatonic": "Minor pentatonic",
}
const NOTE_NAMES: Array[String] = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
const NOTES_PER_OCTAVE: int = 12

## The pitch class of the root: 0 for C up to 11 for B.
var root: int = 0
## One of the names in `SCALES`.
var scale: String = DEFAULT_SCALE


func _init(root_class: int = 0, scale_name: String = DEFAULT_SCALE) -> void:
	root = posmod(root_class, NOTES_PER_OCTAVE)
	scale = scale_name if SCALES.has(scale_name) else DEFAULT_SCALE


static func scale_names() -> PackedStringArray:
	return PackedStringArray(SCALES.keys())


## "C", "F#" and so on, for any pitch or pitch class.
static func note_name(pitch: int) -> String:
	return NOTE_NAMES[posmod(pitch, NOTES_PER_OCTAVE)]


## A pitch with its octave: 60 is "C4", 33 is "A1".
static func pitch_name(pitch: int) -> String:
	return "%s%d" % [note_name(pitch), floori(pitch / float(NOTES_PER_OCTAVE)) - 1]


## The scale as semitones above the root.
func intervals() -> Array:
	return SCALES[scale]


## "C major", "A minor pentatonic".
func label() -> String:
	return "%s %s" % [note_name(root), SCALE_LABELS[scale].to_lower()]


## Whether a pitch belongs to the key, in any octave.
func contains(pitch: int) -> bool:
	return degree(pitch) >= 0


## Whether a pitch is the key's root, in any octave.
func is_root(pitch: int) -> bool:
	return posmod(pitch - root, NOTES_PER_OCTAVE) == 0


## Which note of the scale a pitch is, 0 for the root, or -1 if it is not in
## the key.
func degree(pitch: int) -> int:
	return intervals().find(posmod(pitch - root, NOTES_PER_OCTAVE))


## Every pitch of the key from `low` to `high`, both included, lowest first.
## These are the rows left when a note grid is folded.
func pitches(low: int, high: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for pitch: int in range(maxi(low, 0), mini(high, Note.MAX_PITCH) + 1):
		if contains(pitch):
			found.append(pitch)
	return found


## The pitch of the key nearest to `pitch`; the lower one when two are equally
## near. A pitch already in the key is returned as it is.
func nearest(pitch: int) -> int:
	for distance: int in NOTES_PER_OCTAVE:
		if contains(pitch - distance):
			return pitch - distance
		if contains(pitch + distance):
			return pitch + distance
	return pitch


## The chord built on `root_pitch` from the key's own notes: the root, then
## every other note of the key going up. `size` is how many notes: `TRIAD`,
## `SEVENTH` or `NINTH`. Lowest note first; the first is always `root_pitch`.
##
## In a seven-note scale that stacks thirds, so in C major a triad on D is
## D F A (D minor) and a ninth on it is D F A C E. A five-note scale has no
## thirds to stack, so its chords come out open and wide, and still in key.
##
## A root outside the key keeps its place and takes the rest from the key, as
## if it stood for the key note just below it. Notes that would go above the
## top of the MIDI range are left out.
func chord(root_pitch: int, size: int = TRIAD) -> PackedInt32Array:
	var notes: PackedInt32Array = PackedInt32Array([root_pitch])
	var pitch: int = root_pitch
	var skipped: bool = false
	while notes.size() < size and pitch < Note.MAX_PITCH:
		pitch += 1
		if not contains(pitch):
			continue
		if skipped:
			notes.append(pitch)
		skipped = not skipped
	return notes


func same_as(other: SongKey) -> bool:
	return other != null and root == other.root and scale == other.scale
