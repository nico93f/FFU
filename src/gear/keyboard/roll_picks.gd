class_name RollPicks
extends RefCounted
## What is chosen on a synthesizer's piano roll (`PianoRoll`, iteration 15's
## package C): the selected notes, the bars chosen on the ruler, and the bar
## a paste goes into.
##
## A note is known by where it starts, its step and its pitch
## (`Vector2i(step, pitch)`), never by the object: the song's notes are made
## again whenever they are written, and the selection follows them where
## the edits move them.

## The notes selected, by where they start.
var selected: Dictionary[Vector2i, bool] = {}
## The bars chosen on the ruler, first and last, or (-1, -1).
var bars: Vector2i = Vector2i(-1, -1)
## The bar the next paste goes into, or -1 (then right after the selection).
var paste_at: int = -1

## The song player whose track it chooses in, and that track's index, asked
## each time (not the edits: they keep this, and a pair that keep each other
## would never be freed).
var _music: SongPlayer
var _track: Callable


func _init(plays: SongPlayer, track_of: Callable) -> void:
	_music = plays
	_track = track_of


## Forget the selection and the bars (a song loaded, a section changed).
func forget() -> void:
	selected.clear()
	bars = Vector2i(-1, -1)
	paste_at = -1


## Every note of the loop selected.
func select_all() -> void:
	bars = Vector2i(-1, -1)
	selected.clear()
	for note: Note in _notes():
		selected[Vector2i(note.step, note.pitch)] = true


## Select these notes, in place of what was, or with it.
func select(places: Array[Vector2i], adding: bool = false) -> void:
	if not adding:
		selected.clear()
		bars = Vector2i(-1, -1)
	for at: Vector2i in places:
		selected[at] = true


## A note in or out of the selection, as Shift and a click do.
func toggle(at: Vector2i) -> void:
	bars = Vector2i(-1, -1)
	if selected.has(at):
		selected.erase(at)
	else:
		selected[at] = true


## Every note at a pitch, as a click on the little keyboard does.
func select_pitch(pitch: int, adding: bool) -> void:
	var found: Array[Vector2i] = []
	for note: Note in _notes():
		if note.pitch == pitch:
			found.append(Vector2i(note.step, note.pitch))
	select(found, adding)


## Whole bars chosen on the ruler, `first` to `last`: their notes are
## selected (with what was, `adding`), and a paste goes into the first.
func choose_bars(first: int, last: int, adding: bool = false) -> void:
	var from: int = mini(first, last)
	var to: int = maxi(first, last)
	var found: Array[Vector2i] = []
	for note: Note in _notes():
		var bar: int = note.step / Song.STEPS_PER_BAR
		if bar >= from and bar <= to:
			found.append(Vector2i(note.step, note.pitch))
	select(found, adding)
	bars = Vector2i(from, to)
	paste_at = from


## The selected notes that are still there, inside the loop.
func picked() -> Array[Note]:
	var found: Array[Note] = []
	var steps: int = _length()
	for at: Vector2i in selected:
		var note: Note = _track_now().note_at(at.x, at.y)
		if note != null and note.step < steps:
			found.append(note)
	return found


## Where the selected notes start.
func places() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	found.assign(selected.keys())
	return found


## The notes that start in the bars `first` to `last`.
func in_bars(first: int, last: int) -> Array[Note]:
	var found: Array[Note] = []
	for note: Note in _notes():
		var bar: int = note.step / Song.STEPS_PER_BAR
		if bar >= first and bar <= last:
			found.append(note)
	return found


func _track_now() -> Track:
	return _music.song.tracks[_track.call()]


func _length() -> int:
	return _track_now().length


## The notes that start inside the loop.
func _notes() -> Array[Note]:
	var steps: int = _length()
	var found: Array[Note] = []
	for note: Note in _track_now().notes:
		if note.step < steps:
			found.append(note)
	return found
