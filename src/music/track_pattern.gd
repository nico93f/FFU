class_name TrackPattern
extends RefCounted
## What one track plays in one section of the song: its notes, how many
## steps long its loop is, and the chord part they were written from, if
## any. A track (`Track`) shows the pattern of the section it is on
## (`Track.pattern`), so whatever reads or edits `track.notes` reads or
## edits that section's. Data only: the running song is changed through
## `Music`.

## Every note, sorted by step and then by pitch.
var notes: Array[Note] = []
## How many steps long the loop is, 1 to `Song.MAX_STEPS`.
var length: int = Song.STEPS_PER_BAR
## What an easy instrument wrote here as roles of the chords, or null. See
## `Track.chord_part`.
var chord_part: ChordPart = null
## A drum's pattern holds one hit a step, and pitch and length mean nothing
## to it.
var drum: bool = false

## The same notes by where they start, for `note_at`.
var _by_cell: Dictionary[int, Note] = {}


func _init(for_drum: bool = false) -> void:
	drum = for_drum


func is_empty() -> bool:
	return notes.is_empty()


## How many notes may start on one step.
func notes_per_step() -> int:
	return 1 if drum else Song.NOTES_PER_STEP


## The note that starts on `step` at `pitch`, or null. On a drum the pitch
## is ignored.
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


## Add a note, replacing the one that starts on the same step at the same
## pitch (on a drum: the one on the same step). Returns the note as it is now
## stored, or null if the step already starts as many notes as it can.
func put(note: Note) -> Note:
	var stored: Note = note.copy()
	if drum:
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


## Every note gone, and the chord part they were written from.
func clear() -> void:
	chord_part = null
	clear_notes()


func clear_notes() -> void:
	notes.clear()
	_by_cell.clear()


## Put these notes in place of every note, keeping the chord part.
func rewrite(written: Array[Note]) -> void:
	clear_notes()
	for note: Note in written:
		put(note)


## Becomes what another pattern is: its notes, length and chord part.
func take(other: TrackPattern) -> void:
	length = other.length
	clear()
	chord_part = other.chord_part.copy() if other.chord_part != null else null
	for note: Note in other.notes:
		put(note)


## An independent copy.
func copy() -> TrackPattern:
	var twin: TrackPattern = TrackPattern.new(drum)
	twin.take(self)
	return twin


static func _before(a: Note, b: Note) -> bool:
	return a.step < b.step or (a.step == b.step and a.pitch < b.pitch)


func _cell(step: int, pitch: int) -> int:
	return step * (Note.MAX_PITCH + 1) + (Note.DRUM_PITCH if drum else pitch)
