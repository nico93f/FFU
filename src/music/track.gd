class_name Track
extends RefCounted
## One track of the song: what it is, the sound it has, and its notes.
##
## Reading is free. Anything in the running song is changed through `Music`,
## which also tells the engine; the functions here that change the track are
## for `Music`, and for building a song in code before it is loaded.

## The kind of the three melodic tracks. A drum's kind is the drum it is
## (`kick`, `snare`, `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`), and
## the same as its id.
const SYNTH: StringName = &"synth"
const KICK: StringName = &"kick"
const SNARE: StringName = &"snare"
const HAT: StringName = &"hat"
## Semitones from `home_pitch` to the top of the track's home register.
const HOME_SPAN: int = 24

## The engine's name for the track: `kick`, `snare`, `clap`, `hat`,
## `open_hat`, `tom`, `perc`, `cymbal`, `bass`, `keys`, `lead`.
var id: StringName
## What to call it on a display: "KEYS", "OPEN HAT".
var title: String
## The kind of sound: `synth`, or the kind of drum. Patches are per kind.
var kind: StringName
## The colour of the track's lights, as the engine describes it.
var color: Color
## The id of the track this one cuts off whenever it plays (the closed hat
## cuts off the open hat), or empty.
var chokes: StringName = &""
## The C at the bottom of the two octaves the track mostly lives in. A view of
## the track starts here, and `Music.pitch` measures from here. Notes may go
## anywhere.
var home_pitch: int
## The name of the patch the sound started from. Only a label: the values are
## in `params`.
var patch: String = ""
## Engine parameters of this track by name, where they differ from the
## engine's defaults. Change them with `Music.set_track_param`.
var params: Dictionary[String, float] = {}
## Every note, sorted by step and then by pitch.
var notes: Array[Note] = []
## How many steps long the track's pattern is, 1 to `Song.MAX_STEPS`. It
## loops that many steps from the top of the song: it is at `Music.step`
## modulo this (`Music.track_step`). The song is as long as its longest
## track. Change it with `Music.set_track_length`, or for a song that is not
## playing yet with `Song.set_track_length`.
var length: int = Song.STEPS_PER_BAR
## What an easy instrument wrote here as roles of the chords, or null: while
## it follows (`chord_part.following`), the notes are written from it, and
## written again when the chords change. Given with `Music.set_part`; a
## synth track only. See `ChordPart`.
var chord_part: ChordPart = null

## The same notes by where they start, for `note_at`.
var _by_cell: Dictionary[int, Note] = {}


func _init(
	track_id: StringName,
	track_title: String,
	track_kind: StringName,
	tint: Color,
	home: int = Note.DRUM_PITCH
) -> void:
	id = track_id
	title = track_title
	kind = track_kind
	color = tint
	home_pitch = home


## A track as the engine describes it: one entry of `Song.layout()`.
static func described(entry: Dictionary) -> Track:
	var label: String = entry["label"]
	var track: Track = Track.new(
		StringName(entry["id"]),
		label.to_upper(),
		StringName(entry["kind"]),
		entry["color"],
		entry["home_pitch"]
	)
	track.chokes = StringName(entry["chokes"])
	return track


## A drum track plays one sound: a step holds one hit, and pitch and length
## mean nothing to it.
func is_drum() -> bool:
	return kind != SYNTH


## How many notes may start on one step.
func notes_per_step() -> int:
	return 1 if is_drum() else Song.NOTES_PER_STEP


func is_empty() -> bool:
	return notes.is_empty()


## The note that starts on `step` at `pitch`, or null. On a drum track the
## pitch is ignored.
func note_at(step: int, pitch: int = Note.DRUM_PITCH) -> Note:
	return _by_cell.get(_cell(step, pitch))


func has_note(step: int, pitch: int = Note.DRUM_PITCH) -> bool:
	return _by_cell.has(_cell(step, pitch))


## Every note that starts on `step`, lowest first.
func notes_at(step: int) -> Array[Note]:
	var found: Array[Note] = []
	for note: Note in notes:
		if note.step == step:
			found.append(note)
		elif note.step > step:
			break
	return found


## The note at `pitch` that starts on `step` or is still held there, or null:
## what a note grid shows in that cell. `pattern_length` is the song's length,
## since a note can be held over the loop point.
func note_over(step: int, pitch: int, pattern_length: int) -> Note:
	var starting: Note = note_at(step, pitch)
	if starting != null or is_drum():
		return starting
	for note: Note in notes:
		if note.pitch == pitch and note.length > 1 and note.covers(step, pattern_length):
			return note
	return null


## The lowest and highest pitch used, as (low, high), or (-1, -1) if the track
## is empty.
func pitch_range() -> Vector2i:
	if notes.is_empty():
		return Vector2i(-1, -1)
	var low: int = Note.MAX_PITCH
	var high: int = 0
	for note: Note in notes:
		low = mini(low, note.pitch)
		high = maxi(high, note.pitch)
	return Vector2i(low, high)


## Add a note, replacing the one that starts on the same step at the same
## pitch (on a drum track: the one on the same step). Returns the note as it
## is now stored, or null if the step already starts as many notes as it can.
func put(note: Note) -> Note:
	var stored: Note = note.copy()
	if is_drum():
		stored.pitch = Note.DRUM_PITCH
		stored.length = 1
	var cell: int = _cell(stored.step, stored.pitch)
	var old: Note = _by_cell.get(cell)
	if old != null:
		notes.erase(old)
	elif notes_at(stored.step).size() >= notes_per_step():
		return null
	_by_cell[cell] = stored
	notes.insert(notes.bsearch_custom(stored, _before), stored)
	return stored


## Take away the note that starts on `step` at `pitch`. Returns whether there
## was one.
func remove(step: int, pitch: int = Note.DRUM_PITCH) -> bool:
	var cell: int = _cell(step, pitch)
	var old: Note = _by_cell.get(cell)
	if old == null:
		return false
	_by_cell.erase(cell)
	notes.erase(old)
	return true


## Take away every note that starts on `step`. Returns whether there was one.
func clear_step(step: int) -> bool:
	var found: Array[Note] = notes_at(step)
	for note: Note in found:
		remove(note.step, note.pitch)
	return not found.is_empty()


## Take away every note, and the chord part they were written from: the
## track is empty and plain.
func clear() -> void:
	chord_part = null
	_clear_notes()


## Put these notes in place of every note it has, keeping its chord part:
## for `Music` writing the notes from that part.
func rewrite(written: Array[Note]) -> void:
	_clear_notes()
	for note: Note in written:
		put(note)


## Becomes what another track of the same kind is: its notes, its sound, its
## patch label, its length and its chord part. For building a song in code,
## and for `Music` when a handover takes over.
func take(other: Track) -> void:
	patch = other.patch
	params = other.params.duplicate()
	length = other.length
	clear()
	chord_part = other.chord_part.copy() if other.chord_part != null else null
	for note: Note in other.notes:
		put(note)


## An independent copy.
func copy() -> Track:
	var twin: Track = Track.new(id, title, kind, color, home_pitch)
	twin.chokes = chokes
	twin.take(self)
	return twin


func _clear_notes() -> void:
	notes.clear()
	_by_cell.clear()


static func _before(a: Note, b: Note) -> bool:
	return a.step < b.step or (a.step == b.step and a.pitch < b.pitch)


func _cell(step: int, pitch: int) -> int:
	return step * (Note.MAX_PITCH + 1) + (Note.DRUM_PITCH if is_drum() else pitch)
