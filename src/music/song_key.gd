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
## The seven letters, and the pitch class of each without a sharp or flat.
const LETTERS: Array[String] = ["C", "D", "E", "F", "G", "A", "B"]
const NATURALS: Array[int] = [0, 2, 4, 5, 7, 9, 11]
## A pentatonic scale's chords are those of the seven-note scale it is cut
## from: see `harmony_intervals`.
const PARENT: Dictionary[String, String] = {
	"major_pentatonic": "major", "minor_pentatonic": "minor"
}
## Scales that read best with flats when sharps and flats come out even
## (E flat minor rather than D sharp minor, but F sharp major).
const FLAT_LEANING: Array[String] = ["minor", "dorian", "phrygian", "harmonic_minor"]

## `spelled()` for each key it has been asked of, by root and scale.
static var _spellings: Dictionary[String, PackedStringArray] = {}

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


## "C major", "Bb major", "A minor pentatonic": the root as the key spells
## it (Bb, not A#; Db, not C#), as its chords are.
func label() -> String:
	return "%s %s" % [root_name(), SCALE_LABELS[scale].to_lower()]


## The same for a screen in capitals, the flat sign kept small: "Bb MAJOR".
func upper_label() -> String:
	return "%s %s" % [root_name(), SCALE_LABELS[scale].to_upper()]


## The root as the key spells it: "Bb" in B flat major, "F#" in F sharp
## major.
func root_name() -> String:
	return spelled()[0]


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


# --- harmony: the seven chords and their letters ---


## The seven-note scale the key's chords are built from, as semitones above
## the root: the scale itself, or for a pentatonic one the scale it is cut
## from (major or minor), so that every key has seven chords.
func harmony_intervals() -> Array:
	return SCALES[PARENT.get(scale, scale)]


## The seven notes of `harmony_intervals` spelled as a musician writes them
## in this key: one letter each, with the sharps or flats of its key
## signature. F major is F G A Bb C D E; F sharp major has an E sharp.
func spelled() -> PackedStringArray:
	var key_name: String = "%d %s" % [root, scale]
	if _spellings.has(key_name):
		return _spellings[key_name]
	var intervals: Array = harmony_intervals()
	var best: PackedStringArray = PackedStringArray()
	var best_cost: int = 1000000
	var flats_first: bool = PARENT.get(scale, scale) in FLAT_LEANING
	for first: int in LETTERS.size():
		var lift: int = _accidental(root, first)
		if absi(lift) > 1:
			continue
		var names: PackedStringArray = PackedStringArray()
		var cost: int = 0
		var flats: int = 0
		for degree: int in intervals.size():
			var letter: int = (first + degree) % LETTERS.size()
			var shift: int = _accidental(root + int(intervals[degree]), letter)
			cost += absi(shift) + (10 if absi(shift) > 1 else 0)
			flats += 1 if shift < 0 else 0
			names.append(LETTERS[letter] + _sign(shift))
		# Even: the flats win for a minor-ish key, the sharps for the rest.
		var even_pick: bool = (flats > 0) == flats_first
		if cost < best_cost or (cost == best_cost and even_pick):
			best = names
			best_cost = cost
	_spellings[key_name] = best
	return best


## The name of a pitch as it is written in this key: a note of the key by
## its letter (Bb in F major, A# in B major), any other with the key's own
## leaning (sharps in a sharp key, flats in a flat one).
func spell(pitch: int) -> String:
	var intervals: Array = harmony_intervals()
	var within: int = posmod(pitch - root, NOTES_PER_OCTAVE)
	var at: int = intervals.find(within)
	var names: PackedStringArray = spelled()
	if at >= 0:
		return names[at]
	var flat_key: bool = "".join(names).contains("b")
	if flat_key:
		var above: int = intervals.find(posmod(within + 1, NOTES_PER_OCTAVE))
		if above >= 0:
			return _lowered(names[above])
	var below: int = intervals.find(posmod(within - 1, NOTES_PER_OCTAVE))
	if below >= 0:
		return _raised(names[below])
	return note_name(pitch)


## How far a pitch class is from a letter's natural note, -6 to 5.
static func _accidental(pitch: int, letter: int) -> int:
	return posmod(pitch - NATURALS[letter] + 6, NOTES_PER_OCTAVE) - 6


static func _sign(shift: int) -> String:
	return "#".repeat(shift) if shift > 0 else "b".repeat(-shift)


## A spelled note a half step lower: Bb from B, Eb from E, F from F#.
static func _lowered(spelled_note: String) -> String:
	if spelled_note.ends_with("#"):
		return spelled_note.left(-1)
	return spelled_note + "b"


static func _raised(spelled_note: String) -> String:
	if spelled_note.length() > 1 and spelled_note.ends_with("b"):
		return spelled_note.left(-1)
	return spelled_note + "#"
